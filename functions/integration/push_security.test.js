const {
  describe,
  test,
  before,
  after,
  beforeEach,
} = require("node:test");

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

const STUDENT_A = "student-a";
const STUDENT_B = "student-b";

const DEVICE_A = "installation-student-a";
const DEVICE_B = "installation-student-b";

const NOTIFICATION_A = "notification-student-a";
const NOTIFICATION_B = "notification-student-b";

let testEnv;

// Return a Firestore instance for an authenticated student.
function studentDb(userId) {
  return testEnv.authenticatedContext(userId, {
    email: `${userId}@student.example.com`,
  }).firestore();
}

// Return a Firestore instance without authentication.
function anonymousDb() {
  return testEnv.unauthenticatedContext().firestore();
}

function deviceRef(db, userId, deviceId) {
  return doc(
      db,
      "users",
      userId,
      "device_tokens",
      deviceId,
  );
}

function notificationRef(db, userId, notificationId) {
  return doc(
      db,
      "users",
      userId,
      "notifications",
      notificationId,
  );
}

// Generate a valid device registration document.
function deviceData(deviceId, overrides = {}) {
  return {
    token: deviceId,
    platform: "android",
    enabled: true,
    updatedAt: serverTimestamp(),
    ...overrides,
  };
}

// Generate a server-created notification.
function notificationData(userId, overrides = {}) {
  return {
    recipientId: userId,
    groupId: "security-test-group",
    groupName: "Security Test Group",
    type: "group_message",
    title: "New Group Message",
    body: "A student sent a group message.",
    targetId: "security-test-message",
    actorId: "student-c",
    eventId: "security-test-event",
    isRead: false,
    readAt: null,
    createdAt: Timestamp.now(),
    deliveryStatus: "sent",
    ...overrides,
  };
}

before(async () => {
  // Prevent accidental execution against production.
  if (!process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error(
        "Firestore emulator must be running.",
    );
  }

  const rulesPath = path.resolve(
      __dirname,
      "../../firestore.rules",
  );

  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: fs.readFileSync(rulesPath, "utf8"),
    },
  });
});

after(async () => {
  if (testEnv) {
    await testEnv.cleanup();
  }
});

beforeEach(async () => {
  await testEnv.clearFirestore();

  // Seed test documents without applying client rules.
  await testEnv.withSecurityRulesDisabled(
      async (context) => {
        const db = context.firestore();

        await Promise.all([
          setDoc(
              deviceRef(db, STUDENT_A, DEVICE_A),
              deviceData(DEVICE_A),
          ),
          setDoc(
              deviceRef(db, STUDENT_B, DEVICE_B),
              deviceData(DEVICE_B),
          ),
          setDoc(
              notificationRef(
                  db,
                  STUDENT_A,
                  NOTIFICATION_A,
              ),
              notificationData(STUDENT_A),
          ),
          setDoc(
              notificationRef(
                  db,
                  STUDENT_B,
                  NOTIFICATION_B,
              ),
              notificationData(STUDENT_B),
          ),
        ]);
      },
  );
});

describe("Device registration security rules", () => {
  test("T1: Owner can create a device registration", async () => {
    const db = studentDb(STUDENT_A);

    const deviceId = "new-installation-a";

    await assertSucceeds(
        setDoc(
            deviceRef(db, STUDENT_A, deviceId),
            deviceData(deviceId),
        ),
    );
  });

  test("T2: Owner can read their device registration", async () => {
    const db = studentDb(STUDENT_A);

    await assertSucceeds(
        getDoc(
            deviceRef(db, STUDENT_A, DEVICE_A),
        ),
    );
  });

  test("T3: Owner can list their device registrations", async () => {
    const db = studentDb(STUDENT_A);

    await assertSucceeds(
        getDocs(
            collection(
                db,
                "users",
                STUDENT_A,
                "device_tokens",
            ),
        ),
    );
  });

  test("T4: Owner can update their device registration", async () => {
    const db = studentDb(STUDENT_A);

    await assertSucceeds(
        updateDoc(
            deviceRef(db, STUDENT_A, DEVICE_A),
            {
              enabled: false,
              updatedAt: serverTimestamp(),
            },
        ),
    );
  });

  test("T5: Owner can delete their device registration", async () => {
    const db = studentDb(STUDENT_A);

    await assertSucceeds(
        deleteDoc(
            deviceRef(db, STUDENT_A, DEVICE_A),
        ),
    );
  });

  test("T6: Anonymous user cannot access registrations", async () => {
    const db = anonymousDb();

    await assertFails(
        getDoc(
            deviceRef(db, STUDENT_A, DEVICE_A),
        ),
    );

    await assertFails(
        getDocs(
            collection(
                db,
                "users",
                STUDENT_A,
                "device_tokens",
            ),
        ),
    );

    await assertFails(
        setDoc(
            deviceRef(db, STUDENT_A, "anonymous-device"),
            deviceData("anonymous-device"),
        ),
    );
  });

  test("T7: Student cannot read another student's devices", async () => {
    const db = studentDb(STUDENT_A);

    await assertFails(
        getDoc(
            deviceRef(db, STUDENT_B, DEVICE_B),
        ),
    );

    await assertFails(
        getDocs(
            collection(
                db,
                "users",
                STUDENT_B,
                "device_tokens",
            ),
        ),
    );
  });

  test("T8: Student cannot create another student's device", async () => {
    const db = studentDb(STUDENT_A);

    const deviceId = "unauthorized-device";

    await assertFails(
        setDoc(
            deviceRef(db, STUDENT_B, deviceId),
            deviceData(deviceId),
        ),
    );
  });

  test("T9: Student cannot modify another student's device", async () => {
    const db = studentDb(STUDENT_A);

    await assertFails(
        updateDoc(
            deviceRef(db, STUDENT_B, DEVICE_B),
            {
              enabled: false,
              updatedAt: serverTimestamp(),
            },
        ),
    );

    await assertFails(
        deleteDoc(
            deviceRef(db, STUDENT_B, DEVICE_B),
        ),
    );
  });

  test("T10: Registration token must match document ID", async () => {
    const db = studentDb(STUDENT_A);

    await assertFails(
        setDoc(
            deviceRef(
                db,
                STUDENT_A,
                "installation-mismatch",
            ),
            deviceData("different-installation"),
        ),
    );
  });

  test("T11: Invalid registration fields are rejected", async () => {
    const db = studentDb(STUDENT_A);

    const deviceId = "invalid-registration";

    const invalidDocuments = [
      deviceData(deviceId, {
        platform: "unsupported",
      }),
      deviceData(deviceId, {
        enabled: "true",
      }),
      deviceData(deviceId, {
        token: 12345,
      }),
      deviceData(deviceId, {
        updatedAt: Timestamp.fromMillis(0),
      }),
      deviceData(deviceId, {
        administrator: true,
      }),
      {
        token: deviceId,
        platform: "android",
        updatedAt: serverTimestamp(),
      },
    ];

    for (const data of invalidDocuments) {
      await assertFails(
          setDoc(
              deviceRef(db, STUDENT_A, deviceId),
              data,
          ),
      );
    }
  });

  test("T12: Oversized installation identifiers are rejected", async () => {
    const db = studentDb(STUDENT_A);

    const oversizedId = "a".repeat(1025);

    await assertFails(
        setDoc(
            deviceRef(
                db,
                STUDENT_A,
                oversizedId,
            ),
            deviceData(oversizedId),
        ),
    );
  });
});

describe("Notification delivery security rules", () => {
  test("T13: Owner can read their server notification", async () => {
    const db = studentDb(STUDENT_A);

    await assertSucceeds(
        getDoc(
            notificationRef(
                db,
                STUDENT_A,
                NOTIFICATION_A,
            ),
        ),
    );
  });

  test("T14: Anonymous user cannot access notifications", async () => {
    const db = anonymousDb();

    await assertFails(
        getDoc(
            notificationRef(
                db,
                STUDENT_A,
                NOTIFICATION_A,
            ),
        ),
    );

    await assertFails(
        getDocs(
            collection(
                db,
                "users",
                STUDENT_A,
                "notifications",
            ),
        ),
    );
  });

  test("T15: Student cannot read another student's notifications", async () => {
    const db = studentDb(STUDENT_A);

    await assertFails(
        getDoc(
            notificationRef(
                db,
                STUDENT_B,
                NOTIFICATION_B,
            ),
        ),
    );

    await assertFails(
        getDocs(
            collection(
                db,
                "users",
                STUDENT_B,
                "notifications",
            ),
        ),
    );
  });

  test("T16: Client cannot create server notifications", async () => {
    const db = studentDb(STUDENT_A);

    await assertFails(
        setDoc(
            notificationRef(
                db,
                STUDENT_A,
                "forged-notification",
            ),
            notificationData(STUDENT_A),
        ),
    );
  });

  test("T17: Client cannot modify delivery metadata", async () => {
    const db = studentDb(STUDENT_A);

    const ref = notificationRef(
        db,
        STUDENT_A,
        NOTIFICATION_A,
    );

    await assertFails(
        updateDoc(ref, {
          deliveryStatus: "pending",
        }),
    );

    await assertFails(
        updateDoc(ref, {
          deliveryStatus: "failed",
          isRead: true,
          readAt: serverTimestamp(),
        }),
    );

    await assertFails(
        updateDoc(ref, {
          deliveryAttemptCount: 100,
        }),
    );
  });

  test("T18: Client cannot modify notification routing fields", async () => {
    const db = studentDb(STUDENT_A);

    const ref = notificationRef(
        db,
        STUDENT_A,
        NOTIFICATION_A,
    );

    const unauthorizedChanges = [
      {recipientId: STUDENT_B},
      {groupId: "unauthorized-group"},
      {targetId: "unauthorized-target"},
      {type: "campus_announcement"},
      {title: "Modified title"},
      {body: "Modified body"},
      {actorId: STUDENT_A},
    ];

    for (const changes of unauthorizedChanges) {
      await assertFails(
          updateDoc(ref, changes),
      );
    }
  });

  test("T19: Owner can mark a notification as read", async () => {
    const db = studentDb(STUDENT_A);

    const ref = notificationRef(
        db,
        STUDENT_A,
        NOTIFICATION_A,
    );

    await assertSucceeds(
        updateDoc(ref, {
          isRead: true,
          readAt: serverTimestamp(),
        }),
    );

    // The read status cannot be reversed by the client.
    await assertFails(
        updateDoc(ref, {
          isRead: false,
          readAt: null,
        }),
    );
  });

  test("T20: Unauthorized read updates and deletion are rejected", async () => {
    const db = studentDb(STUDENT_A);

    const ownRef = notificationRef(
        db,
        STUDENT_A,
        NOTIFICATION_A,
    );

    const otherRef = notificationRef(
        db,
        STUDENT_B,
        NOTIFICATION_B,
    );

    await assertFails(
        updateDoc(otherRef, {
          isRead: true,
          readAt: serverTimestamp(),
        }),
    );

    await assertFails(
        updateDoc(ownRef, {
          isRead: true,
          readAt: Timestamp.fromMillis(0),
        }),
    );

    await assertFails(
        deleteDoc(ownRef),
    );

    await assertFails(
        deleteDoc(otherRef),
    );
  });
});
