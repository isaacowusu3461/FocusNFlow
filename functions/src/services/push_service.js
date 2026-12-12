const {getFirestore, FieldValue} = require("firebase-admin/firestore");
const {getMessaging} = require("firebase-admin/messaging");
const logger = require("firebase-functions/logger");

const {
  isValidIdentifier,
  isValidDevice,
  isValidNotification,
  shouldSendPush,
  selectDeviceIds,
  chunkItems,
  buildPrivateMessage,
  isInvalidRegistrationError,
} = require("../utils/push_utils");

// Claim a notification before sending to prevent duplicate processing.
async function claimDelivery(notificationRef, firestore) {
  return firestore.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(notificationRef);

    if (!snapshot.exists) {
      return false;
    }

    const notification = snapshot.data();

    if (notification.isRead === true ||
        notification.pushDeliveryStatus) {
      return false;
    }

    transaction.update(notificationRef, {
      pushDeliveryStatus: "processing",
      pushAttemptedAt: FieldValue.serverTimestamp(),
    });

    return true;
  });
}

// Save the final delivery result.
async function finishDelivery(notificationRef, result) {
  await notificationRef.update({
    pushDeliveryStatus: result.status,
    pushSuccessCount: result.successCount || 0,
    pushFailureCount: result.failureCount || 0,
    pushCompletedAt: FieldValue.serverTimestamp(),
  });
}

// Remove invalid registrations only when they have not changed.
async function removeInvalidDevice(
    firestore,
    deviceRef,
    originalUpdateTime,
) {
  return firestore.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(deviceRef);

    if (!snapshot.exists) {
      return false;
    }

    if (!originalUpdateTime ||
        !snapshot.updateTime?.isEqual(originalUpdateTime)) {
      return false;
    }

    transaction.delete(deviceRef);

    return true;
  });
}

// Verify that the recipient still has permission to receive the push.
async function checkDeliveryContext({
  firestore,
  userRef,
  notificationRef,
  userId,
  notificationId,
  originalNotification,
}) {
  const groupRef = firestore
      .collection("study_groups")
      .doc(originalNotification.groupId);

  const [
    userSnapshot,
    groupSnapshot,
    notificationSnapshot,
  ] = await Promise.all([
    userRef.get(),
    groupRef.get(),
    notificationRef.get(),
  ]);

  if (!userSnapshot.exists ||
      !groupSnapshot.exists ||
      !notificationSnapshot.exists) {
    return "missing_context";
  }

  const user = userSnapshot.data();
  const group = groupSnapshot.data();
  const notification = notificationSnapshot.data();

  if (!isValidNotification(
      userId,
      notificationId,
      notification,
  )) {
    return "notification_ineligible";
  }

  if (notification.pushDeliveryStatus !== "processing" ||
      notification.groupId !== originalNotification.groupId ||
      notification.targetId !== originalNotification.targetId ||
      notification.type !== originalNotification.type) {
    return "notification_changed";
  }

  if (!Array.isArray(group.memberIds) ||
      !group.memberIds.includes(userId)) {
    return "membership_revoked";
  }

  if (!shouldSendPush(notification.type, user.preferences)) {
    return "preference_disabled";
  }

  return null;
}

// Determine the delivery result from the actual FCM responses.
function getDeliveryStatus(result) {
  if (result.successCount > 0 && result.failureCount > 0) {
    return "partial";
  }

  if (result.successCount > 0) {
    return "sent";
  }

  if (result.failureCount > 0) {
    return "failed";
  }

  return "no_devices";
}

async function deliverNotification({
  userId,
  notificationId,
  firestore = getFirestore(),
  messaging = getMessaging(),
}) {
  const result = {
    status: "skipped",
    successCount: 0,
    failureCount: 0,
  };

  // Reject malformed IDs before creating document references.
  if (!isValidIdentifier(userId) ||
      !isValidIdentifier(notificationId)) {
    return result;
  }

  const userRef = firestore.collection("users").doc(userId);

  const notificationRef = userRef
      .collection("notifications")
      .doc(notificationId);

  const notificationSnapshot = await notificationRef.get();

  if (!notificationSnapshot.exists) {
    return result;
  }

  const notification = notificationSnapshot.data();

  if (!isValidNotification(
      userId,
      notificationId,
      notification,
  )) {
    return result;
  }

  const claimed = await claimDelivery(
      notificationRef,
      firestore,
  );

  if (!claimed) {
    return result;
  }

  const context = {
    firestore,
    userRef,
    notificationRef,
    userId,
    notificationId,
    originalNotification: notification,
  };

  try {
    const initialRestriction = await checkDeliveryContext(context);

    if (initialRestriction) {
      result.status = initialRestriction;

      await finishDelivery(notificationRef, result);

      return result;
    }

    const deviceSnapshot = await userRef
        .collection("device_tokens")
        .where("enabled", "==", true)
        .get();

    const devices = deviceSnapshot.docs.map((document) => ({
      id: document.id,
      data: document.data(),
    }));

    const deviceIds = selectDeviceIds(devices);

    if (deviceIds.length === 0) {
      result.status = "no_devices";

      await finishDelivery(notificationRef, result);

      return result;
    }

    const message = buildPrivateMessage({
      userId,
      notificationId,
      notification,
    });

    const batches = chunkItems(deviceIds, 500);

    let stoppedReason = null;

    for (const batch of batches) {
      // Membership and preferences may change during processing.
      const restriction = await checkDeliveryContext(context);

      if (restriction) {
        stoppedReason = restriction;
        break;
      }

      // Fetch current registration documents before sending.
      const currentDevices = await Promise.all(
          batch.map((fid) => userRef
              .collection("device_tokens")
              .doc(fid)
              .get()),
      );

      const eligibleDevices = currentDevices.filter(
          (document) => document.exists &&
            isValidDevice(document.id, document.data()),
      );

      if (eligibleDevices.length === 0) {
        continue;
      }

      // Check authorization again after fetching the devices.
      const finalRestriction = await checkDeliveryContext(context);

      if (finalRestriction) {
        stoppedReason = finalRestriction;
        break;
      }

      const messages = eligibleDevices.map((document) => ({
        ...message,
        fid: document.id,
      }));

      let response;

      try {
        response = await messaging.sendEach(messages);
      } catch (error) {
        result.failureCount += messages.length;

        logger.error("Push delivery batch failed.", {
          notificationId,
          code: error.code || "unknown",
        });

        continue;
      }

      // Count individual responses instead of assuming success.
      for (let index = 0;
        index < eligibleDevices.length;
        index++) {
        const delivery = response.responses?.[index];

        if (delivery?.success === true) {
          result.successCount++;
          continue;
        }

        result.failureCount++;

        if (isInvalidRegistrationError(delivery?.error)) {
          const document = eligibleDevices[index];

          try {
            await removeInvalidDevice(
                firestore,
                document.ref,
                document.updateTime,
            );
          } catch (cleanupError) {
            logger.warn("Invalid device cleanup failed.", {
              code: cleanupError.code || "unknown",
            });
          }
        }

        // Do not expose installation IDs or private content.
        logger.warn("Individual push delivery failed.", {
          notificationId,
          code: delivery?.error?.code || "unknown",
        });
      }
    }

    if (stoppedReason) {
      result.status = result.successCount > 0 ?
        "partial" : stoppedReason;
    } else {
      result.status = getDeliveryStatus(result);
    }

    await finishDelivery(notificationRef, result);

    logger.info("Push notification processing completed.", {
      notificationId,
      status: result.status,
      successCount: result.successCount,
      failureCount: result.failureCount,
    });

    return result;
  } catch (error) {
    // Preserve any successful deliveries already recorded.
    result.status = result.successCount > 0 ?
      "partial" : "failed";

    logger.error("Push notification processing failed.", {
      notificationId,
      code: error.code || "unknown",
    });

    try {
      await finishDelivery(notificationRef, result);
    } catch (updateError) {
      logger.error("Unable to save push delivery status.", {
        notificationId,
        code: updateError.code || "unknown",
      });
    }

    return result;
  }
}

module.exports = {
  claimDelivery,
  finishDelivery,
  removeInvalidDevice,
  checkDeliveryContext,
  getDeliveryStatus,
  deliverNotification,
};
