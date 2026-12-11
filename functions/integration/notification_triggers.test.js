const {test, before, after} = require("node:test");
const assert = require("node:assert/strict");
const {randomUUID} = require("node:crypto");

const {
  initializeApp,
  deleteApp,
} = require("firebase-admin/app");

const {
  getFirestore,
  FieldValue,
  Timestamp,
} = require("firebase-admin/firestore");

const {getStorage} = require("firebase-admin/storage");

const {
  createGroupNotifications,
} = require("../src/services/notification_service");

const PROJECT_ID = "demo-focusnflow";

const BUCKET = `${PROJECT_ID}.appspot.com`;

let app;
let db;
let bucket;

const runId = randomUUID();

const owner = `owner-${runId}`;
const member = `member-${runId}`;
const outsider = `outsider-${runId}`;

const groupId = `group-${runId}`;

function groupRef() {
  return db.collection("study_groups").doc(groupId);
}

function sessionRef(id) {
  return groupRef().collection("sessions").doc(id);
}

function messageRef(id) {
  return groupRef().collection("messages").doc(id);
}

function resourceRef(id) {
  return groupRef().collection("resources").doc(id);
}

function notifications(userId) {
  return db.collection("users")
      .doc(userId)
      .collection("notifications");
}

async function findNotifications(userId, type, targetId) {
  const snapshot = await notifications(userId).get();

  return snapshot.docs.filter((document) => {
    const data = document.data();

    return data.type === type &&
      data.targetId === targetId;
  });
}

async function waitForNotification(
    userId,
    type,
    targetId,
    timeout = 30000,
) {
  const deadline = Date.now() + timeout;

  while (Date.now() < deadline) {
    const results = await findNotifications(
        userId,
        type,
        targetId,
    );

    if (results.length > 0) {
      return results;
    }

    await new Promise((resolve) => {
      setTimeout(resolve, 300);
    });
  }

  throw new Error(
      `Notification not received: ${type}, ${targetId}`,
  );
}

async function expectNoNotification(
    userId,
    type,
    targetId,
    duration = 3000,
) {
  const deadline = Date.now() + duration;

  while (Date.now() < deadline) {
    const results = await findNotifications(
        userId,
        type,
        targetId,
    );

    assert.equal(results.length, 0);

    await new Promise((resolve) => {
      setTimeout(resolve, 300);
    });
  }
}

async function createSession(id) {
  const start = Date.now() + 86400000;

  await sessionRef(id).set({
    groupId,
    title: "Flutter Revision",
    description: "Review course materials.",
    location: "Library",
    organizerId: owner,
    organizerName: "Group Owner",
    startAt: Timestamp.fromMillis(start),
    endAt: Timestamp.fromMillis(start + 3600000),
    responses: {
      [owner]: "accepted",
      [member]: "pending",
    },
    status: "active",
    revision: 1,
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  });
}

async function createMessage(id, overrides = {}) {
  await messageRef(id).set({
    senderId: owner,
    senderName: "Group Owner",
    text: "Remember our study session.",
    createdAt: FieldValue.serverTimestamp(),
    clientCreatedAt: Timestamp.now(),
    isDeleted: false,
    deletedAt: null,
    deletedBy: null,
    ...overrides,
  });
}

async function uploadResource(id, options = {}) {
  const storagePath =
    `study_groups/${groupId}/resources/${id}`;

  const content = Buffer.from("FocusNFlow study notes");

  if (!options.skipMetadata) {
    await resourceRef(id).set({
      fileName: "notes.txt",
      storagePath,
      contentType: "text/plain",
      sizeBytes: options.invalidSize ?
        content.length + 10 :
        content.length,
      uploaderId: owner,
      uploaderName: "Group Owner",
      createdAt: FieldValue.serverTimestamp(),
    });
  }

  await bucket.file(storagePath).save(content, {
    resumable: false,
    metadata: {
      contentType: "text/plain",
      metadata: {
        uploaderId: owner,
        groupId,
        resourceId: id,
      },
    },
  });
}

function notificationPayload(targetId, eventId) {
  return {
    eventId,
    groupId,
    type: "group_message",
    title: "New Group Message",
    body: "A member sent a message.",
    targetId,
    actorId: owner,
    excludedIds: [owner],
  };
}

before(async () => {
  if (!process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error("Firestore emulator is required.");
  }

  if (!process.env.FIREBASE_STORAGE_EMULATOR_HOST) {
    throw new Error("Storage emulator is required.");
  }

  app = initializeApp({
    projectId: PROJECT_ID,
    storageBucket: BUCKET,
  });

  db = getFirestore(app);
  bucket = getStorage(app).bucket();

  await groupRef().set({
    name: "Integration Test Group",
    description: "Group for automated backend testing.",
    courseCode: "CSC 6360",
    ownerId: owner,
    ownerName: "Group Owner",
    maxMembers: 10,
    memberIds: [owner, member],
    memberNames: {
      [owner]: "Group Owner",
      [member]: "Group Member",
    },
    memberCount: 2,
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  });
});

after(async () => {
  if (app) {
    await deleteApp(app);
  }
});

// Firestore-triggered functions.

test("T13: Session creation generates invitation", async () => {
  const id = "session-invitation";

  await createSession(id);

  const results = await waitForNotification(
      member,
      "session_invitation",
      id,
  );

  assert.equal(results.length, 1);
  assert.equal(results[0].data().recipientId, member);
});

test("T14: Session organizer is excluded", async () => {
  const id = "session-owner-exclusion";

  await createSession(id);

  await waitForNotification(
      member,
      "session_invitation",
      id,
  );

  await expectNoNotification(
      owner,
      "session_invitation",
      id,
  );
});

test("T15: Nonmember is excluded from invitation", async () => {
  const id = "session-outsider";

  await createSession(id);

  await waitForNotification(
      member,
      "session_invitation",
      id,
  );

  await expectNoNotification(
      outsider,
      "session_invitation",
      id,
  );
});

test("T16: Session revision generates notification", async () => {
  const id = "session-revision";

  await createSession(id);

  await waitForNotification(
      member,
      "session_invitation",
      id,
  );

  await sessionRef(id).update({
    title: "Updated Flutter Revision",
    revision: 2,
    updatedAt: FieldValue.serverTimestamp(),
  });

  const results = await waitForNotification(
      member,
      "session_revised",
      id,
  );

  assert.equal(results.length, 1);
});

test("T17: Session cancellation generates notification", async () => {
  const id = "session-cancellation";

  await createSession(id);

  await waitForNotification(
      member,
      "session_invitation",
      id,
  );

  await sessionRef(id).update({
    status: "cancelled",
    updatedAt: FieldValue.serverTimestamp(),
  });

  await waitForNotification(
      member,
      "session_cancelled",
      id,
  );

  await waitForNotification(
      owner,
      "session_cancelled",
      id,
  );
});

test("T18: Acceptance does not generate revision notification", async () => {
  const id = "session-acceptance";

  await createSession(id);

  await waitForNotification(
      member,
      "session_invitation",
      id,
  );

  await sessionRef(id).update({
    [`responses.${member}`]: "accepted",
    updatedAt: FieldValue.serverTimestamp(),
  });

  await expectNoNotification(
      member,
      "session_revised",
      id,
  );
});

test("T19: Decline does not generate revision notification", async () => {
  const id = "session-decline";

  await createSession(id);

  await waitForNotification(
      member,
      "session_invitation",
      id,
  );

  await sessionRef(id).update({
    [`responses.${member}`]: "declined",
    updatedAt: FieldValue.serverTimestamp(),
  });

  await expectNoNotification(
      member,
      "session_revised",
      id,
  );
});

test("T20: Group message generates notification", async () => {
  const id = "message-created";

  await createMessage(id);

  const results = await waitForNotification(
      member,
      "group_message",
      id,
  );

  assert.equal(results.length, 1);

  assert.equal(
      results[0].data().body.includes(
          "Remember our study session.",
      ),
      false,
  );
});

test("T21: Message sender and nonmember are excluded", async () => {
  const id = "message-exclusion";

  await createMessage(id);

  await waitForNotification(
      member,
      "group_message",
      id,
  );

  await expectNoNotification(
      owner,
      "group_message",
      id,
  );

  await expectNoNotification(
      outsider,
      "group_message",
      id,
  );
});

test("T22: Deleted messages do not generate notifications", async () => {
  const id = "deleted-message";

  await createMessage(id, {
    isDeleted: true,
    text: "",
  });

  await expectNoNotification(
      member,
      "group_message",
      id,
  );
});

// Storage-triggered functions.

test("T23: Completed resource upload generates notification", async () => {
  const id = "valid-resource";

  await uploadResource(id);

  const results = await waitForNotification(
      member,
      "resource_shared",
      id,
  );

  assert.equal(results.length, 1);
});

test("T24: Missing resource metadata is rejected", async () => {
  const id = "missing-metadata";

  await uploadResource(id, {
    skipMetadata: true,
  });

  await expectNoNotification(
      member,
      "resource_shared",
      id,
  );
});

test("T25: Invalid resource metadata is rejected", async () => {
  const id = "invalid-metadata";

  await uploadResource(id, {
    invalidSize: true,
  });

  await expectNoNotification(
      member,
      "resource_shared",
      id,
  );
});

test("T26: Unrelated Storage path is ignored", async () => {
  const id = `unrelated-${runId}`;

  await bucket.file(`unrelated/${id}`).save(
      Buffer.from("Unrelated file"),
      {
        resumable: false,
        metadata: {
          contentType: "text/plain",
        },
      },
  );

  await expectNoNotification(
      member,
      "resource_shared",
      id,
  );
});

// Backend reliability and duplicate prevention.

test("T27: Repeated event does not create duplicates", async () => {
  const id = "duplicate-event";

  const payload = notificationPayload(
      id,
      `duplicate-${runId}`,
  );

  const first = await createGroupNotifications(payload);
  const second = await createGroupNotifications(payload);

  assert.equal(first.created, 1);
  assert.equal(second.created, 0);
  assert.equal(second.skipped, 1);

  const results = await findNotifications(
      member,
      "group_message",
      id,
  );

  assert.equal(results.length, 1);
});

test("T28: Duplicate processing preserves read status", async () => {
  const id = "preserve-read";

  const payload = notificationPayload(
      id,
      `read-${runId}`,
  );

  await createGroupNotifications(payload);

  const results = await findNotifications(
      member,
      "group_message",
      id,
  );

  assert.equal(results.length, 1);

  await results[0].ref.update({
    isRead: true,
    readAt: FieldValue.serverTimestamp(),
  });

  await createGroupNotifications(payload);

  const updated = await results[0].ref.get();

  assert.equal(updated.data().isRead, true);
  assert.ok(updated.data().readAt);
});

test("T29: Missing group is handled safely", async () => {
  const payload = notificationPayload(
      "missing-group",
      `missing-${runId}`,
  );

  const result = await createGroupNotifications({
    ...payload,
    groupId: `nonexistent-${runId}`,
  });

  assert.equal(result.created, 0);
  assert.equal(result.skipped, 0);
});

test("T30: Concurrent processing prevents duplicates", async () => {
  const id = "concurrent-event";

  const payload = notificationPayload(
      id,
      `concurrent-${runId}`,
  );

  const results = await Promise.all([
    createGroupNotifications(payload),
    createGroupNotifications(payload),
    createGroupNotifications(payload),
  ]);

  const totalCreated = results.reduce(
      (total, result) => total + result.created,
      0,
  );

  assert.equal(totalCreated, 1);

  const documents = await findNotifications(
      member,
      "group_message",
      id,
  );

  assert.equal(documents.length, 1);
});
