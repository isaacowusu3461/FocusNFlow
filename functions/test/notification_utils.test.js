const {test} = require("node:test");
const assert = require("node:assert/strict");

const {
  NotificationType,
  notificationId,
  getRecipients,
  truncateText,
  getSessionUpdateType,
  parseResourcePath,
  resourceMatchesObject,
} = require("../src/utils/notification_utils");

// Notification types

test("T1: Notification types contain all supported events", () => {
  assert.equal(Object.keys(NotificationType).length, 5);
});

test("T2: Notification types cannot be modified", () => {
  assert.equal(Object.isFrozen(NotificationType), true);
});

// Notification identity and duplicate prevention

test("T3: Notification ID is deterministic", () => {
  const first = notificationId("event1", "user1", "group_message");
  const second = notificationId("event1", "user1", "group_message");

  assert.equal(first, second);
});

test("T4: Different events produce different IDs", () => {
  assert.notEqual(
      notificationId("event1", "user1", "group_message"),
      notificationId("event2", "user1", "group_message"),
  );
});

test("T5: Different recipients produce different IDs", () => {
  assert.notEqual(
      notificationId("event1", "user1", "group_message"),
      notificationId("event1", "user2", "group_message"),
  );
});

test("T6: Different notification types produce different IDs", () => {
  assert.notEqual(
      notificationId("event1", "user1", "group_message"),
      notificationId("event1", "user1", "resource_shared"),
  );
});

test("T7: Notification ID is a valid SHA-256 hash", () => {
  const id = notificationId("event1", "user1", "group_message");

  assert.match(id, /^[a-f0-9]{64}$/);
});

test("T8: Missing event ID is rejected", () => {
  assert.throws(() => {
    notificationId("", "user1", "group_message");
  });
});

test("T9: Missing recipient ID is rejected", () => {
  assert.throws(() => {
    notificationId("event1", "", "group_message");
  });
});

test("T10: Missing notification type is rejected", () => {
  assert.throws(() => {
    notificationId("event1", "user1", "");
  });
});

// Notification recipient selection

test("T11: All valid group members are selected", () => {
  assert.deepEqual(
      getRecipients(["user1", "user2", "user3"]),
      ["user1", "user2", "user3"],
  );
});

test("T12: Initiating user is excluded", () => {
  assert.deepEqual(
      getRecipients(["user1", "user2"], ["user1"]),
      ["user2"],
  );
});

test("T13: Multiple excluded users are removed", () => {
  assert.deepEqual(
      getRecipients(
          ["user1", "user2", "user3"],
          ["user1", "user3"],
      ),
      ["user2"],
  );
});

test("T14: Duplicate recipients are removed", () => {
  assert.deepEqual(
      getRecipients(["user1", "user1", "user2"]),
      ["user1", "user2"],
  );
});

test("T15: Empty recipient IDs are ignored", () => {
  assert.deepEqual(
      getRecipients(["", "user1", ""]),
      ["user1"],
  );
});

test("T16: Whitespace-only recipient IDs are ignored", () => {
  assert.deepEqual(
      getRecipients(["   ", "user1"]),
      ["user1"],
  );
});

test("T17: Non-string recipient IDs are ignored", () => {
  assert.deepEqual(
      getRecipients([null, 12, true, "user1"]),
      ["user1"],
  );
});

test("T18: Empty membership produces no recipients", () => {
  assert.deepEqual(getRecipients([]), []);
});

test("T19: Invalid membership produces no recipients", () => {
  assert.deepEqual(getRecipients(null), []);
  assert.deepEqual(getRecipients("user1"), []);
});

test("T20: Excluding every member produces no recipients", () => {
  assert.deepEqual(
      getRecipients(["user1", "user2"], ["user1", "user2"]),
      [],
  );
});

// Notification text validation

test("T21: Short notification text remains unchanged", () => {
  assert.equal(
      truncateText("New study session"),
      "New study session",
  );
});

test("T22: Notification text is trimmed", () => {
  assert.equal(
      truncateText("  New message  "),
      "New message",
  );
});

test("T23: Long notification text is truncated", () => {
  const result = truncateText("a".repeat(200));

  assert.equal(result.length, 120);
  assert.equal(result.endsWith("..."), true);
});

test("T24: Custom notification text limit is supported", () => {
  const result = truncateText("a".repeat(100), 30);

  assert.equal(result.length, 30);
});

test("T25: Text at the exact limit remains unchanged", () => {
  const text = "a".repeat(120);

  assert.equal(truncateText(text), text);
});

test("T26: Invalid notification text becomes empty", () => {
  assert.equal(truncateText(null), "");
  assert.equal(truncateText(100), "");
});

// Study session event detection

test("T27: Session cancellation generates cancellation event", () => {
  assert.equal(
      getSessionUpdateType(
          {status: "active", revision: 1},
          {status: "cancelled", revision: 1},
      ),
      NotificationType.SESSION_CANCELLED,
  );
});

test("T28: Session revision generates revision event", () => {
  assert.equal(
      getSessionUpdateType(
          {status: "active", revision: 1},
          {status: "active", revision: 2},
      ),
      NotificationType.SESSION_REVISED,
  );
});

test("T29: Session acceptance does not generate update event", () => {
  assert.equal(
      getSessionUpdateType(
          {
            status: "active",
            revision: 1,
            responses: {user2: "pending"},
          },
          {
            status: "active",
            revision: 1,
            responses: {user2: "accepted"},
          },
      ),
      null,
  );
});

test("T30: Session decline does not generate update event", () => {
  assert.equal(
      getSessionUpdateType(
          {
            status: "active",
            revision: 1,
            responses: {user2: "pending"},
          },
          {
            status: "active",
            revision: 1,
            responses: {user2: "declined"},
          },
      ),
      null,
  );
});

test("T31: Unchanged session produces no notification", () => {
  const session = {
    status: "active",
    revision: 1,
  };

  assert.equal(getSessionUpdateType(session, session), null);
});

test("T32: Previously cancelled session is ignored", () => {
  assert.equal(
      getSessionUpdateType(
          {status: "cancelled", revision: 1},
          {status: "cancelled", revision: 1},
      ),
      null,
  );
});

test("T33: Cancellation takes priority over revision", () => {
  assert.equal(
      getSessionUpdateType(
          {status: "active", revision: 1},
          {status: "cancelled", revision: 2},
      ),
      NotificationType.SESSION_CANCELLED,
  );
});

test("T34: Missing session snapshots are ignored", () => {
  assert.equal(getSessionUpdateType(null, {}), null);
  assert.equal(getSessionUpdateType({}, null), null);
});

test("T35: Invalid revision values are ignored", () => {
  assert.equal(
      getSessionUpdateType(
          {status: "active", revision: "1"},
          {status: "active", revision: "2"},
      ),
      null,
  );
});

test("T36: Decreasing revision does not generate event", () => {
  assert.equal(
      getSessionUpdateType(
          {status: "active", revision: 2},
          {status: "active", revision: 1},
      ),
      null,
  );
});

// Firebase Storage resource path validation

test("T37: Valid resource path is parsed", () => {
  assert.deepEqual(
      parseResourcePath("study_groups/group1/resources/resource1"),
      {
        groupId: "group1",
        resourceId: "resource1",
      },
  );
});

test("T38: Unrelated Storage paths are rejected", () => {
  assert.equal(
      parseResourcePath("profile_images/user1/avatar.png"),
      null,
  );
});

test("T39: Incomplete resource paths are rejected", () => {
  assert.equal(
      parseResourcePath("study_groups/group1/resources/"),
      null,
  );
});

test("T40: Nested resource paths are rejected", () => {
  assert.equal(
      parseResourcePath(
          "study_groups/group1/resources/resource1/file.pdf",
      ),
      null,
  );
});

test("T41: Invalid resource path values are rejected", () => {
  assert.equal(parseResourcePath(null), null);
  assert.equal(parseResourcePath(100), null);
});

// Create sample resource data for Storage validation tests.

function createResourceFixture() {
  const resource = {
    fileName: "lecture_notes.pdf",
    storagePath: "study_groups/group1/resources/resource1",
    contentType: "application/pdf",
    sizeBytes: 2048,
    uploaderId: "user1",
    uploaderName: "Student One",
  };

  const object = {
    name: "study_groups/group1/resources/resource1",
    size: "2048",
    contentType: "application/pdf",
    metadata: {
      uploaderId: "user1",
      groupId: "group1",
      resourceId: "resource1",
    },
  };

  return {resource, object};
}

// Resource upload metadata consistency

test("T42: Matching resource and Storage metadata are accepted", () => {
  const {resource, object} = createResourceFixture();

  assert.equal(resourceMatchesObject(resource, object), true);
});

test("T43: Mismatched file size is rejected", () => {
  const {resource, object} = createResourceFixture();

  object.size = "4096";

  assert.equal(resourceMatchesObject(resource, object), false);
});

test("T44: Mismatched content type is rejected", () => {
  const {resource, object} = createResourceFixture();

  object.contentType = "image/png";

  assert.equal(resourceMatchesObject(resource, object), false);
});

test("T45: Mismatched uploader identity is rejected", () => {
  const {resource, object} = createResourceFixture();

  object.metadata.uploaderId = "user2";

  assert.equal(resourceMatchesObject(resource, object), false);
});

test("T46: Mismatched group identity is rejected", () => {
  const {resource, object} = createResourceFixture();

  object.metadata.groupId = "group2";

  assert.equal(resourceMatchesObject(resource, object), false);
});

test("T47: Mismatched resource identity is rejected", () => {
  const {resource, object} = createResourceFixture();

  object.metadata.resourceId = "resource2";

  assert.equal(resourceMatchesObject(resource, object), false);
});

test("T48: Empty uploaded object is rejected", () => {
  const {resource, object} = createResourceFixture();

  object.size = "0";
  resource.sizeBytes = 0;

  assert.equal(resourceMatchesObject(resource, object), false);
});

test("T49: Oversized uploaded object is rejected", () => {
  const {resource, object} = createResourceFixture();

  const size = 10 * 1024 * 1024 + 1;

  object.size = String(size);
  resource.sizeBytes = size;

  assert.equal(resourceMatchesObject(resource, object), false);
});

test("T50: Missing resource or object metadata is rejected", () => {
  const {resource, object} = createResourceFixture();

  assert.equal(resourceMatchesObject(null, object), false);
  assert.equal(resourceMatchesObject(resource, null), false);

  delete object.metadata;

  assert.equal(resourceMatchesObject(resource, object), false);
});
