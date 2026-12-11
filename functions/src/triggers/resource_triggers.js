const {
  onObjectFinalized,
} = require("firebase-functions/v2/storage");

const {
  getFirestore,
} = require("firebase-admin/firestore");

const logger = require("firebase-functions/logger");

const {
  NotificationType,
  parseResourcePath,
  resourceMatchesObject,
} = require("../utils/notification_utils");

const {
  createGroupNotifications,
} = require("../services/notification_service");

const onStudyResourceUploaded = onObjectFinalized(
    {
      retry: true,
    },
    async (event) => {
      const object = event.data;

      const path = parseResourcePath(object.name);

      if (!path) {
        return;
      }

      const {groupId, resourceId} = path;

      const db = getFirestore();

      const resourceSnapshot = await db
          .collection("study_groups")
          .doc(groupId)
          .collection("resources")
          .doc(resourceId)
          .get();

      if (!resourceSnapshot.exists) {
        logger.warn("Resource metadata not found.", {
          groupId,
          resourceId,
        });

        return;
      }

      const resource = resourceSnapshot.data();

      if (!resourceMatchesObject(resource, object)) {
        logger.warn("Resource metadata validation failed.", {
          groupId,
          resourceId,
        });

        return;
      }

      await createGroupNotifications({
        eventId: event.id,
        groupId,
        type: NotificationType.RESOURCE_SHARED,
        title: "New Study Resource",
        body: `${resource.uploaderName} shared ${resource.fileName}.`,
        targetId: resourceId,
        actorId: resource.uploaderId,
        excludedIds: [resource.uploaderId],
      });
    },
);

module.exports = {
  onStudyResourceUploaded,
};
