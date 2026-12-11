const {
  onDocumentCreated,
  onDocumentUpdated,
} = require("firebase-functions/v2/firestore");

const {
  NotificationType,
  getSessionUpdateType,
} = require("../utils/notification_utils");

const {
  createGroupNotifications,
} = require("../services/notification_service");

const SESSION_PATH =
  "study_groups/{groupId}/sessions/{sessionId}";

const onStudySessionCreated = onDocumentCreated(
    {
      document: SESSION_PATH,
      region: "us-east1",
      retry: true,
    },
    async (event) => {
      const session = event.data?.data();

      if (!session || session.status !== "active") {
        return;
      }

      await createGroupNotifications({
        eventId: event.id,
        groupId: event.params.groupId,
        type: NotificationType.SESSION_INVITATION,
        title: "New Study Session",
        body: `${session.organizerName} invited you to ${session.title}.`,
        targetId: event.params.sessionId,
        actorId: session.organizerId,
        excludedIds: [session.organizerId],
      });
    },
);

const onStudySessionUpdated = onDocumentUpdated(
    {
      document: SESSION_PATH,
      region: "us-east1",
      retry: true,
    },
    async (event) => {
      const before = event.data?.before.data();
      const after = event.data?.after.data();

      const type = getSessionUpdateType(before, after);

      if (!type) {
        return;
      }

      const cancelled =
        type === NotificationType.SESSION_CANCELLED;

      await createGroupNotifications({
        eventId: event.id,
        groupId: event.params.groupId,
        type,
        title: cancelled ?
          "Study Session Cancelled" :
          "Study Session Revised",
        body: cancelled ?
          `${after.title} has been cancelled.` :
          `${after.title} has been revised. Please review the new schedule.`,
        targetId: event.params.sessionId,
        actorId: cancelled ? "" : after.organizerId,
        excludedIds: cancelled ? [] : [after.organizerId],
      });
    },
);

module.exports = {
  onStudySessionCreated,
  onStudySessionUpdated,
};
