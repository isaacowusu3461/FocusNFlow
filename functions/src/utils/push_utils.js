const PushType = Object.freeze({
  SESSION_INVITATION: "session_invitation",
  SESSION_REVISED: "session_revised",
  SESSION_CANCELLED: "session_cancelled",
  GROUP_MESSAGE: "group_message",
  RESOURCE_SHARED: "resource_shared",
  CAMPUS_ANNOUNCEMENT: "campus_announcement",
});

const CAMPUS_TOPIC = "campus_announcements";
const CHANNEL_ID = "focusnflow_notifications";

const privateTypes = new Set([
  PushType.SESSION_INVITATION,
  PushType.SESSION_REVISED,
  PushType.SESSION_CANCELLED,
  PushType.GROUP_MESSAGE,
  PushType.RESOURCE_SHARED,
]);

// Check whether a value can safely be used as a document ID.
function isValidIdentifier(value) {
  return typeof value === "string" &&
    value.length > 0 &&
    value.length <= 1024 &&
    value !== "." &&
    value !== ".." &&
    !/\s|\//.test(value);
}

// Device documents currently store the FID in the token field.
function isValidDevice(documentId, data) {
  return !!data &&
    isValidIdentifier(documentId) &&
    data.token === documentId &&
    data.platform === "android" &&
    data.enabled === true;
}

function isPrivateType(type) {
  return privateTypes.has(type);
}

// Apply the user's notification preferences.
function shouldSendPush(type, preferences = {}) {
  if (!isPrivateType(type)) {
    return false;
  }

  const settings = preferences || {};

  switch (type) {
    case PushType.SESSION_INVITATION:
      return settings.allowGroupInvites !== false;

    case PushType.SESSION_REVISED:
    case PushType.SESSION_CANCELLED:
      return settings.allowStudyReminders !== false;

    case PushType.GROUP_MESSAGE:
    case PushType.RESOURCE_SHARED:
      return true;

    default:
      return false;
  }
}

// Validate the notification before attempting delivery.
function isValidNotification(userId, notificationId, notification) {
  return !!notification &&
    isValidIdentifier(userId) &&
    isValidIdentifier(notificationId) &&
    notification.recipientId === userId &&
    isPrivateType(notification.type) &&
    isValidIdentifier(notification.groupId) &&
    isValidIdentifier(notification.targetId) &&
    notification.isRead === false;
}

// Remove invalid and duplicate device registrations.
function selectDeviceIds(devices) {
  if (!Array.isArray(devices)) {
    return [];
  }

  const ids = new Set();

  for (const device of devices) {
    if (device && isValidDevice(device.id, device.data)) {
      ids.add(device.id);
    }
  }

  return [...ids];
}

// Divide device IDs into manageable batches.
function chunkItems(items, size = 500) {
  if (!Array.isArray(items)) {
    throw new TypeError("Items must be an array.");
  }

  if (!Number.isInteger(size) || size < 1 || size > 500) {
    throw new RangeError("Batch size must be between 1 and 500.");
  }

  const batches = [];

  for (let index = 0; index < items.length; index += size) {
    batches.push(items.slice(index, index + size));
  }

  return batches;
}

// Keep private notification content out of the Android notification tray.
function buildPrivateMessage({
  userId,
  notificationId,
  notification,
}) {
  if (!isValidNotification(userId, notificationId, notification)) {
    throw new Error("Invalid private notification.");
  }

  return {
    notification: {
      title: "New study activity",
      body: "Open FocusNFlow to view your notification.",
    },
    data: {
      notificationId,
      recipientId: userId,
      type: notification.type,
    },
    android: {
      priority: "high",
      ttl: 60 * 60 * 1000,
      notification: {
        channelId: CHANNEL_ID,
        icon: "ic_notification",
        tag: notificationId,
        visibility: "private",
      },
    },
  };
}

// Only remove registrations when the error clearly identifies
// an invalid or unregistered messaging destination.
function isInvalidRegistrationError(error) {
  const code = error?.code;

  return [
    "messaging/registration-token-not-registered",
    "messaging/invalid-registration-token",
  ].includes(code);
}

function isValidAnnouncement(title, body) {
  return typeof title === "string" &&
    title.trim().length > 0 &&
    title.trim().length <= 100 &&
    typeof body === "string" &&
    body.trim().length > 0 &&
    body.trim().length <= 500;
}

// Campus announcements must contain public information only.
function buildCampusAnnouncement(title, body) {
  if (!isValidAnnouncement(title, body)) {
    throw new Error("Invalid campus announcement.");
  }

  return {
    topic: CAMPUS_TOPIC,
    notification: {
      title: title.trim(),
      body: body.trim(),
    },
    data: {
      type: PushType.CAMPUS_ANNOUNCEMENT,
    },
    android: {
      priority: "normal",
      ttl: 24 * 60 * 60 * 1000,
      notification: {
        channelId: CHANNEL_ID,
        icon: "ic_notification",
      },
    },
  };
}

module.exports = {
  PushType,
  CAMPUS_TOPIC,
  CHANNEL_ID,
  isValidIdentifier,
  isValidDevice,
  isPrivateType,
  shouldSendPush,
  isValidNotification,
  selectDeviceIds,
  chunkItems,
  buildPrivateMessage,
  isInvalidRegistrationError,
  isValidAnnouncement,
  buildCampusAnnouncement,
};
