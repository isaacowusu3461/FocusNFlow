const {
  getFirestore,
  FieldValue,
} = require("firebase-admin/firestore");

const logger = require("firebase-functions/logger");

const {
  notificationId,
  getRecipients,
  truncateText,
} = require("../utils/notification_utils");

// Create notifications using a transaction to prevent
// duplicate documents when Firebase retries an event.
async function createGroupNotifications({
  eventId,
  groupId,
  type,
  title,
  body,
  targetId,
  actorId,
  excludedIds = [],
}) {
  const db = getFirestore();

  const groupRef = db
      .collection("study_groups")
      .doc(groupId);

  const result = await db.runTransaction(async (transaction) => {
    const groupSnapshot = await transaction.get(groupRef);

    if (!groupSnapshot.exists) {
      return {
        created: 0,
        skipped: 0,
      };
    }

    const group = groupSnapshot.data();

    const recipients = getRecipients(
        group.memberIds,
        excludedIds,
    );

    const references = recipients.map((recipientId) => {
      const id = notificationId(
          eventId,
          recipientId,
          type,
      );

      return db
          .collection("users")
          .doc(recipientId)
          .collection("notifications")
          .doc(id);
    });

    if (references.length === 0) {
      return {
        created: 0,
        skipped: 0,
      };
    }

    // Firestore transactions require all reads before writes.
    const snapshots = await transaction.getAll(...references);

    let created = 0;
    let skipped = 0;

    for (let index = 0; index < recipients.length; index++) {
      if (snapshots[index].exists) {
        skipped++;
        continue;
      }

      transaction.create(references[index], {
        recipientId: recipients[index],
        groupId,
        groupName: group.name || "Study Group",
        type,
        title: truncateText(title, 100),
        body: truncateText(body, 200),
        targetId,
        actorId: actorId || "",
        eventId,
        isRead: false,
        readAt: null,
        createdAt: FieldValue.serverTimestamp(),
      });

      created++;
    }

    return {
      created,
      skipped,
    };
  });

  logger.info("Group notification processing completed.", {
    eventId,
    groupId,
    type,
    created: result.created,
    skipped: result.skipped,
  });

  return result;
}

module.exports = {
  createGroupNotifications,
};
