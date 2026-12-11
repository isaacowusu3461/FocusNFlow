const {test, before, after, beforeEach} = require("node:test");
const fs = require("node:fs");
const path = require("node:path");

const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require("@firebase/rules-unit-testing");

const {
  doc,
  collection,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
  deleteDoc,
  serverTimestamp,
  Timestamp,
} = require("firebase/firestore");

const PROJECT_ID = "demo-focusnflow";

let testEnv;

function notificationRef(db, userId = "user1") {
  return doc(
      db,
      "users",
      userId,
      "notifications",
      "notification1",
  );
}

function notificationData() {
  return {
    recipientId: "user1",
    groupId: "group1",
    groupName: "Mobile Development",
    type: "session_invitation",
    title: "New Study Session",
    body: "You have been invited to a study session.",
    targetId: "session1",
    actorId: "user2",
    eventId: "event1",
    isRead: false,
    readAt: null,
    createdAt: Timestamp.now(),
  };
}

function ownerDb() {
  return testEnv.authenticatedContext("user1").firestore();
}

function otherUserDb() {
  return testEnv.authenticatedContext("user2").firestore();
}

before(async () => {
  if (!process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error("Firestore emulator is required.");
  }

  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      host: "127.0.0.1",
      port: 8080,
      rules: fs.readFileSync(
          path.resolve(__dirname, "../../firestore.rules"),
          "utf8",
      ),
    },
  });
});

beforeEach(async () => {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
        notificationRef(context.firestore()),
        notificationData(),
    );
  });
});

after(async () => {
  if (testEnv) {
    await testEnv.cleanup();
  }
});

test("T1: Recipient can read their notification", async () => {
  await assertSucceeds(
      getDoc(notificationRef(ownerDb())),
  );
});

test("T2: Recipient can query their notifications", async () => {
  await assertSucceeds(
      getDocs(collection(
          ownerDb(),
          "users",
          "user1",
          "notifications",
      )),
  );
});

test("T3: Another user cannot read the notification", async () => {
  await assertFails(
      getDoc(notificationRef(otherUserDb())),
  );
});

test("T4: Another user cannot query notifications", async () => {
  await assertFails(
      getDocs(collection(
          otherUserDb(),
          "users",
          "user1",
          "notifications",
      )),
  );
});

test("T5: Unauthenticated users cannot read notifications", async () => {
  const db = testEnv.unauthenticatedContext().firestore();

  await assertFails(
      getDoc(notificationRef(db)),
  );
});

test("T6: Clients cannot create notifications", async () => {
  const ref = doc(
      ownerDb(),
      "users",
      "user1",
      "notifications",
      "forged-notification",
  );

  await assertFails(
      setDoc(ref, notificationData()),
  );
});

test("T7: Recipient can mark notification as read", async () => {
  await assertSucceeds(
      updateDoc(notificationRef(ownerDb()), {
        isRead: true,
        readAt: serverTimestamp(),
      }),
  );
});

test("T8: Another user cannot mark notification as read", async () => {
  await assertFails(
      updateDoc(notificationRef(otherUserDb()), {
        isRead: true,
        readAt: serverTimestamp(),
      }),
  );
});

test("T9: Notification content cannot be modified", async () => {
  await assertFails(
      updateDoc(notificationRef(ownerDb()), {
        title: "Modified notification",
        isRead: true,
        readAt: serverTimestamp(),
      }),
  );
});

test("T10: Notification recipient cannot be changed", async () => {
  await assertFails(
      updateDoc(notificationRef(ownerDb()), {
        recipientId: "user2",
        isRead: true,
        readAt: serverTimestamp(),
      }),
  );
});

test("T11: Invalid read timestamp is rejected", async () => {
  await assertFails(
      updateDoc(notificationRef(ownerDb()), {
        isRead: true,
        readAt: Timestamp.fromMillis(1000),
      }),
  );
});

test("T12: Recipient cannot delete notification", async () => {
  await assertFails(
      deleteDoc(notificationRef(ownerDb())),
  );
});
