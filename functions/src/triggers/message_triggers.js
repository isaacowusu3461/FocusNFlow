const {
  onDocumentCreated,
} = require("firebase-functions/v2/firestore");

const {
  NotificationType,
} = require("../utils/notification_utils");

const {
  createGroupNotifications,
} = require("../services/notification_service");

const onGroupMessageCreated = onDocumentCreated(
    {
      document: "study_groups/{groupId}/messages/{messageId}",
      region: "us-east1",
      retry: true,
    },
    async (event) => {
      const message = event.data?.data();

      if (
        !message ||
        message.isDeleted ||
        typeof message.text !== "string" ||
        !message.text.trim()
      ) {
        return;
      }

      // Do not include private message content in notifications.
      await createGroupNotifications({
        eventId: event.id,
        groupId: event.params.groupId,
        type: NotificationType.GROUP_MESSAGE,
        title: "New Group Message",
        body: `${message.senderName} sent a message in your study group.`,
        targetId: event.params.messageId,
        actorId: message.senderId,
        excludedIds: [message.senderId],
      });
    },
);

module.exports = {
  onGroupMessageCreated,
};
