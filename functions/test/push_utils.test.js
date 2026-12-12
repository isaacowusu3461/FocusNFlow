const test = require("node:test");
const assert = require("node:assert/strict");

const {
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
} = require("../src/utils/push_utils");

function createNotification(overrides = {}) {
  return {
    recipientId: "student-1",
    groupId: "group-1",
    targetId: "session-1",
    type: PushType.SESSION_INVITATION,
    title: "Private session invitation",
    body: "Meet at the library at 10 AM.",
    groupName: "Private study group",
    isRead: false,
    ...overrides,
  };
}

function createDevice(id, overrides = {}) {
  return {
    id,
    data: {
      token: id,
      platform: "android",
      enabled: true,
      ...overrides,
    },
  };
}

test("T1: Valid identifiers are accepted", () => {
  assert.equal(isValidIdentifier("student-1"), true);
  assert.equal(isValidIdentifier("notification_123"), true);
});

test("T2: Empty and invalid identifiers are rejected", () => {
  assert.equal(isValidIdentifier(""), false);
  assert.equal(isValidIdentifier(null), false);
  assert.equal(isValidIdentifier(123), false);
  assert.equal(isValidIdentifier("a".repeat(1025)), false);
});

test("T3: Identifiers with whitespace or slashes are rejected", () => {
  assert.equal(isValidIdentifier("student 1"), false);
  assert.equal(isValidIdentifier("student/1"), false);
  assert.equal(isValidIdentifier("."), false);
  assert.equal(isValidIdentifier(".."), false);
});

test("T4: Valid Android device is accepted", () => {
  const device = createDevice("installation-1");

  assert.equal(isValidDevice(device.id, device.data), true);
});

test("T5: Disabled devices are rejected", () => {
  const device = createDevice("installation-1", {
    enabled: false,
  });

  assert.equal(isValidDevice(device.id, device.data), false);
});

test("T6: Unsupported device platforms are rejected", () => {
  const device = createDevice("installation-1", {
    platform: "unknown",
  });

  assert.equal(isValidDevice(device.id, device.data), false);
});

test("T7: Mismatched installation IDs are rejected", () => {
  const device = createDevice("installation-1", {
    token: "installation-2",
  });

  assert.equal(isValidDevice(device.id, device.data), false);
});

test("T8: Private notification types are recognized", () => {
  assert.equal(isPrivateType(PushType.SESSION_INVITATION), true);
  assert.equal(isPrivateType(PushType.SESSION_REVISED), true);
  assert.equal(isPrivateType(PushType.SESSION_CANCELLED), true);
  assert.equal(isPrivateType(PushType.GROUP_MESSAGE), true);
  assert.equal(isPrivateType(PushType.RESOURCE_SHARED), true);
});

test("T9: Unknown and campus types are not private types", () => {
  assert.equal(isPrivateType("unknown"), false);
  assert.equal(isPrivateType(PushType.CAMPUS_ANNOUNCEMENT), false);
});

test("T10: Session invitations respect invitation preferences", () => {
  assert.equal(shouldSendPush(
      PushType.SESSION_INVITATION,
      {allowGroupInvites: false},
  ), false);

  assert.equal(shouldSendPush(
      PushType.SESSION_INVITATION,
      {allowGroupInvites: true},
  ), true);
});

test("T11: Session revisions respect reminder preferences", () => {
  assert.equal(shouldSendPush(
      PushType.SESSION_REVISED,
      {allowStudyReminders: false},
  ), false);

  assert.equal(shouldSendPush(
      PushType.SESSION_REVISED,
      {allowStudyReminders: true},
  ), true);
});

test("T12: Session cancellations respect reminder preferences", () => {
  assert.equal(shouldSendPush(
      PushType.SESSION_CANCELLED,
      {allowStudyReminders: false},
  ), false);

  assert.equal(shouldSendPush(
      PushType.SESSION_CANCELLED,
      {allowStudyReminders: true},
  ), true);
});

test("T13: Messages and resources remain independently enabled", () => {
  const preferences = {
    allowGroupInvites: false,
    allowStudyReminders: false,
  };

  assert.equal(
      shouldSendPush(PushType.GROUP_MESSAGE, preferences),
      true,
  );

  assert.equal(
      shouldSendPush(PushType.RESOURCE_SHARED, preferences),
      true,
  );
});

test("T14: Missing preferences use the default enabled behavior", () => {
  assert.equal(
      shouldSendPush(PushType.SESSION_INVITATION),
      true,
  );

  assert.equal(
      shouldSendPush(PushType.SESSION_REVISED, null),
      true,
  );

  assert.equal(shouldSendPush("unknown"), false);
});

test("T15: Valid private notification is accepted", () => {
  assert.equal(isValidNotification(
      "student-1",
      "notification-1",
      createNotification(),
  ), true);
});

test("T16: Notification recipient mismatch is rejected", () => {
  assert.equal(isValidNotification(
      "student-2",
      "notification-1",
      createNotification(),
  ), false);
});

test("T17: Invalid notification routing information is rejected", () => {
  assert.equal(isValidNotification(
      "student-1",
      "notification-1",
      createNotification({groupId: ""}),
  ), false);

  assert.equal(isValidNotification(
      "student-1",
      "notification-1",
      createNotification({targetId: ""}),
  ), false);
});

test("T18: Read notifications are not sent again", () => {
  assert.equal(isValidNotification(
      "student-1",
      "notification-1",
      createNotification({isRead: true}),
  ), false);
});

test("T19: Device selection removes duplicates and invalid devices", () => {
  const devices = [
    createDevice("installation-1"),
    createDevice("installation-1"),
    createDevice("installation-2"),
    createDevice("installation-3", {enabled: false}),
    createDevice("installation-4", {platform: "unknown"}),
    null,
  ];

  assert.deepEqual(selectDeviceIds(devices), [
    "installation-1",
    "installation-2",
  ]);
});

test("T20: Device selection handles empty and invalid input", () => {
  assert.deepEqual(selectDeviceIds([]), []);
  assert.deepEqual(selectDeviceIds(null), []);
  assert.deepEqual(selectDeviceIds("invalid"), []);
});

test("T21: Device batches respect the Firebase batch limit", () => {
  const devices = Array.from(
      {length: 1201},
      (_, index) => `installation-${index}`,
  );

  const batches = chunkItems(devices);

  assert.equal(batches.length, 3);
  assert.equal(batches[0].length, 500);
  assert.equal(batches[1].length, 500);
  assert.equal(batches[2].length, 201);

  assert.deepEqual(batches.flat(), devices);
  assert.deepEqual(chunkItems([]), []);

  assert.throws(() => chunkItems(devices, 501));
  assert.throws(() => chunkItems(devices, 0));
});

test("T22: Private push payload does not expose sensitive content", () => {
  const notification = createNotification();

  const message = buildPrivateMessage({
    userId: "student-1",
    notificationId: "notification-1",
    notification,
  });

  assert.equal(
      message.notification.title,
      "New study activity",
  );

  assert.equal(message.data.notificationId, "notification-1");
  assert.equal(message.data.recipientId, "student-1");

  assert.equal(
      message.android.notification.channelId,
      CHANNEL_ID,
  );

  assert.equal(
      message.android.notification.tag,
      "notification-1",
  );

  assert.equal(
      message.android.notification.visibility,
      "private",
  );

  const payload = JSON.stringify(message);

  assert.equal(payload.includes(notification.title), false);
  assert.equal(payload.includes(notification.body), false);
  assert.equal(payload.includes(notification.groupName), false);
  assert.equal(payload.includes(notification.groupId), false);
  assert.equal(payload.includes(notification.targetId), false);

  assert.throws(() => buildPrivateMessage({
    userId: "wrong-user",
    notificationId: "notification-1",
    notification,
  }));
});

test("T23: Only definitive registration errors trigger cleanup", () => {
  assert.equal(isInvalidRegistrationError({
    code: "messaging/registration-token-not-registered",
  }), true);

  assert.equal(isInvalidRegistrationError({
    code: "messaging/invalid-registration-token",
  }), true);

  assert.equal(isInvalidRegistrationError({
    code: "messaging/server-unavailable",
  }), false);

  assert.equal(isInvalidRegistrationError({
    code: "messaging/invalid-argument",
  }), false);

  assert.equal(isInvalidRegistrationError(null), false);
});

test("T24: Campus announcement input is validated", () => {
  assert.equal(
      isValidAnnouncement("Campus update", "Library is open."),
      true,
  );

  assert.equal(isValidAnnouncement("", "Body"), false);
  assert.equal(isValidAnnouncement("Title", " "), false);

  assert.equal(
      isValidAnnouncement("a".repeat(101), "Body"),
      false,
  );

  assert.equal(
      isValidAnnouncement("Title", "a".repeat(501)),
      false,
  );
});

test("T25: Campus announcements use the public topic", () => {
  const message = buildCampusAnnouncement(
      " Campus update ",
      " Library is open. ",
  );

  assert.equal(message.topic, CAMPUS_TOPIC);
  assert.equal(message.notification.title, "Campus update");
  assert.equal(message.notification.body, "Library is open.");

  assert.equal(
      message.data.type,
      PushType.CAMPUS_ANNOUNCEMENT,
  );

  assert.equal(message.data.recipientId, undefined);
  assert.equal(message.android.priority, "normal");

  assert.throws(() => buildCampusAnnouncement("", ""));
});
