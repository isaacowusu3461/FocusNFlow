const crypto = require("node:crypto");

const NotificationType = Object.freeze({
  SESSION_INVITATION: "session_invitation",
  SESSION_REVISED: "session_revised",
  SESSION_CANCELLED: "session_cancelled",
  GROUP_MESSAGE: "group_message",
  RESOURCE_SHARED: "resource_shared",
});

// Generate a consistent ID so repeated events do not
// create duplicate notification documents.
function notificationId(eventId, recipientId, type) {
  if (!eventId || !recipientId || !type) {
    throw new Error("Notification identity is incomplete.");
  }

  return crypto
      .createHash("sha256")
      .update(JSON.stringify([eventId, recipientId, type]))
      .digest("hex");
}

// Only current group members should receive notifications.
function getRecipients(memberIds, excludedIds = []) {
  if (!Array.isArray(memberIds)) {
    return [];
  }

  const excluded = new Set(excludedIds);

  return [...new Set(memberIds)]
      .filter((id) => {
        return typeof id === "string" &&
          id.trim().length > 0 &&
          !excluded.has(id);
      });
}

// Keep notification text short and readable.
function truncateText(value, maxLength = 120) {
  if (typeof value !== "string") {
    return "";
  }

  const text = value.trim();

  if (text.length <= maxLength) {
    return text;
  }

  return text.substring(0, maxLength - 3) + "...";
}

// Determine whether a session update requires a notification.
// Ordinary acceptance and decline responses are ignored.
function getSessionUpdateType(before, after) {
  if (!before || !after) {
    return null;
  }

  if (
    before.status !== "cancelled" &&
    after.status === "cancelled"
  ) {
    return NotificationType.SESSION_CANCELLED;
  }

  if (
    after.status === "active" &&
    Number.isInteger(before.revision) &&
    Number.isInteger(after.revision) &&
    after.revision > before.revision
  ) {
    return NotificationType.SESSION_REVISED;
  }

  return null;
}

// Parse only resource paths belonging to our application.
function parseResourcePath(path) {
  if (typeof path !== "string") {
    return null;
  }

  const match = path.match(
      /^study_groups\/([^/]+)\/resources\/([^/]+)$/,
  );

  if (!match) {
    return null;
  }

  return {
    groupId: match[1],
    resourceId: match[2],
  };
}

function resourceMatchesObject(resource, object) {
  if (!resource || !object) {
    return false;
  }

  const path = parseResourcePath(object.name);

  if (!path) {
    return false;
  }

  const metadata = object.metadata || {};
  const size = Number(object.size);

  return Number.isInteger(size) &&
    size > 0 &&
    size <= 10 * 1024 * 1024 &&
    resource.storagePath === object.name &&
    resource.sizeBytes === size &&
    resource.contentType === object.contentType &&
    resource.uploaderId === metadata.uploaderId &&
    path.groupId === metadata.groupId &&
    path.resourceId === metadata.resourceId;
}

module.exports = {
  NotificationType,
  notificationId,
  getRecipients,
  truncateText,
  getSessionUpdateType,
  parseResourcePath,
  resourceMatchesObject,
};
