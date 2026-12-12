const {
  onDocumentCreated,
} = require("firebase-functions/v2/firestore");

const logger = require("firebase-functions/logger");

const {
  deliverNotification,
} = require("../services/push_service");

const {
  isValidNotification,
} = require("../utils/push_utils");

const onNotificationCreated = onDocumentCreated(
    {
      document: "users/{userId}/notifications/{notificationId}",
      region: "us-east1",
      retry: false,
      timeoutSeconds: 120,
      maxInstances: 10,
    },
    async (event) => {
      // FCM is not supported by the Firebase Emulator Suite.
      // Never send real push messages during emulator tests.
      if (process.env.FUNCTIONS_EMULATOR === "true" ||
          process.env.FIRESTORE_EMULATOR_HOST) {
        logger.info("Push delivery skipped in emulator.");
        return;
      }

      if (!event.data) {
        return;
      }

      const {userId, notificationId} = event.params;

      const notification = event.data.data();

      if (!isValidNotification(
          userId,
          notificationId,
          notification,
      )) {
        logger.warn("Invalid push notification ignored.", {
          notificationId,
        });

        return;
      }

      await deliverNotification({
        userId,
        notificationId,
      });
    },
);

module.exports = {
  onNotificationCreated,
};
