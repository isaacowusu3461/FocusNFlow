const test = require("node:test");
const assert = require("node:assert/strict");

const {
  deliverNotification,
} = require("../src/services/push_service");

const {
  PushType,
} = require("../src/utils/push_utils");

const USER_ID = "student-1";
const GROUP_ID = "group-1";
const NOTIFICATION_ID = "notification-1";

const USER_PATH = `users/${USER_ID}`;
const GROUP_PATH = `study_groups/${GROUP_ID}`;
const NOTIFICATION_PATH =
  `${USER_PATH}/notifications/${NOTIFICATION_ID}`;
const DEVICES_PATH = `${USER_PATH}/device_tokens`;

// Create an isolated Firestore substitute for backend unit testing.
function createMockFirestore(initialDocuments) {
  const documents = new Map();
  const versions = new Map();

  for (const [documentPath, data] of Object.entries(initialDocuments)) {
    documents.set(documentPath, {...data});
    versions.set(documentPath, 1);
  }

  function write(documentPath, data) {
    documents.set(documentPath, {
      ...documents.get(documentPath),
      ...data,
    });

    versions.set(
        documentPath,
        (versions.get(documentPath) || 0) + 1,
    );
  }

  function remove(documentPath) {
    documents.delete(documentPath);

    versions.set(
        documentPath,
        (versions.get(documentPath) || 0) + 1,
    );
  }

  function createSnapshot(documentPath) {
    const exists = documents.has(documentPath);
    const version = versions.get(documentPath) || 0;

    const data = exists ?
      {...documents.get(documentPath)} : undefined;

    return {
      id: documentPath.split("/").pop(),
      exists,
      data: () => data,
      ref: createDocumentRef(documentPath),
      updateTime: {
        version,
        isEqual(other) {
          return other?.version === version;
        },
      },
    };
  }

  function createDocumentRef(documentPath) {
    return {
      path: documentPath,

      id: documentPath.split("/").pop(),

      collection(name) {
        return createCollectionRef(`${documentPath}/${name}`);
      },

      async get() {
        return createSnapshot(documentPath);
      },

      async update(data) {
        if (!documents.has(documentPath)) {
          throw new Error("Document does not exist.");
        }

        write(documentPath, data);
      },

      async delete() {
        remove(documentPath);
      },
    };
  }

  function createCollectionRef(collectionPath) {
    return {
      doc(id) {
        return createDocumentRef(`${collectionPath}/${id}`);
      },

      where(field, operator, value) {
        assert.equal(operator, "==");

        return {
          async get() {
            const prefix = `${collectionPath}/`;

            const docs = [...documents.keys()]
                .filter((documentPath) => {
                  if (!documentPath.startsWith(prefix)) {
                    return false;
                  }

                  const remainingPath =
                    documentPath.slice(prefix.length);

                  return !remainingPath.includes("/") &&
                    documents.get(documentPath)[field] === value;
                })
                .map(createSnapshot);

            return {docs};
          },
        };
      },
    };
  }

  // Serialize transactions to simulate competing delivery claims.
  let pendingTransaction = Promise.resolve();

  const firestore = {
    collection(name) {
      return createCollectionRef(name);
    },

    runTransaction(callback) {
      const operation = pendingTransaction.then(async () => {
        const writes = [];

        const transaction = {
          async get(ref) {
            return createSnapshot(ref.path);
          },

          update(ref, data) {
            writes.push(() => write(ref.path, data));
          },

          delete(ref) {
            writes.push(() => remove(ref.path));
          },
        };

        const result = await callback(transaction);

        for (const applyWrite of writes) {
          applyWrite();
        }

        return result;
      });

      pendingTransaction = operation.catch(() => {});

      return operation;
    },
  };

  return {
    firestore,
    documents,
    write,
    remove,
  };
}

// Create valid device registration data.
function createDevice(id, overrides = {}) {
  return {
    token: id,
    platform: "android",
    enabled: true,
    ...overrides,
  };
}

function createNotification(overrides = {}) {
  return {
    recipientId: USER_ID,
    groupId: GROUP_ID,
    targetId: "session-1",
    type: PushType.SESSION_INVITATION,
    title: "Private session title",
    body: "Private study session location and time",
    groupName: "Private group name",
    isRead: false,
    ...overrides,
  };
}

function successResponse() {
  return {
    success: true,
    messageId: "mock-message-id",
  };
}

function failureResponse(code) {
  return {
    success: false,
    error: {code},
  };
}

// Prepare a new isolated delivery environment for every test.
function createEnvironment({
  notification = {},
  preferences = {},
  devices = [createDevice("device-1")],
  memberIds = [USER_ID, "student-2"],
  sendHandler,
} = {}) {
  const initialDocuments = {
    [USER_PATH]: {
      uid: USER_ID,
      preferences,
    },
    [GROUP_PATH]: {
      memberIds,
    },
    [NOTIFICATION_PATH]: createNotification(notification),
  };

  for (const device of devices) {
    initialDocuments[`${DEVICES_PATH}/${device.token}`] = device;
  }

  const database = createMockFirestore(initialDocuments);

  const sentMessages = [];

  const messaging = {
    async sendEach(messages) {
      sentMessages.push(...messages);

      const responses = sendHandler ?
        await sendHandler(messages, database) :
        messages.map(() => successResponse());

      return {
        responses,
        successCount: responses.filter(
            (response) => response.success,
        ).length,
        failureCount: responses.filter(
            (response) => !response.success,
        ).length,
      };
    },
  };

  return {
    ...database,
    sentMessages,

    async deliver(overrides = {}) {
      return deliverNotification({
        userId: USER_ID,
        notificationId: NOTIFICATION_ID,
        firestore: database.firestore,
        messaging,
        ...overrides,
      });
    },

    notification() {
      return database.documents.get(NOTIFICATION_PATH);
    },
  };
}

test("T1: Valid notification is delivered and invalid IDs are rejected",
    async () => {
      const environment = createEnvironment();

      const invalid = await environment.deliver({
        userId: "invalid/user",
      });

      assert.equal(invalid.status, "skipped");
      assert.equal(environment.sentMessages.length, 0);

      const result = await environment.deliver();

      assert.equal(result.status, "sent");
      assert.equal(result.successCount, 1);
      assert.equal(environment.sentMessages.length, 1);
    });

test("T2: Concurrent delivery attempts claim a notification only once",
    async () => {
      const environment = createEnvironment();

      const results = await Promise.all([
        environment.deliver(),
        environment.deliver(),
      ]);

      assert.equal(environment.sentMessages.length, 1);

      assert.equal(
          results.filter((result) => result.status === "sent").length,
          1,
      );

      assert.equal(
          results.filter((result) => result.status === "skipped").length,
          1,
      );
    });

test("T3: Already delivered notification is skipped", async () => {
  const environment = createEnvironment({
    notification: {
      pushDeliveryStatus: "sent",
    },
  });

  const result = await environment.deliver();

  assert.equal(result.status, "skipped");
  assert.equal(environment.sentMessages.length, 0);
});

test("T4: Missing recipient account prevents delivery", async () => {
  const environment = createEnvironment();

  environment.remove(USER_PATH);

  const result = await environment.deliver();

  assert.equal(result.status, "missing_context");
  assert.equal(environment.sentMessages.length, 0);
});

test("T5: Missing study group prevents delivery", async () => {
  const environment = createEnvironment();

  environment.remove(GROUP_PATH);

  const result = await environment.deliver();

  assert.equal(result.status, "missing_context");
  assert.equal(environment.sentMessages.length, 0);
});

test("T6: Revoked group membership prevents delivery", async () => {
  const environment = createEnvironment({
    memberIds: ["student-2"],
  });

  const result = await environment.deliver();

  assert.equal(result.status, "membership_revoked");
  assert.equal(environment.sentMessages.length, 0);
});

test("T7: Disabled invitation preference is respected", async () => {
  const environment = createEnvironment({
    preferences: {
      allowGroupInvites: false,
    },
  });

  const result = await environment.deliver();

  assert.equal(result.status, "preference_disabled");
  assert.equal(environment.sentMessages.length, 0);
});

test("T8: Disabled study reminder preference is respected", async () => {
  const environment = createEnvironment({
    notification: {
      type: PushType.SESSION_REVISED,
    },
    preferences: {
      allowStudyReminders: false,
    },
  });

  const result = await environment.deliver();

  assert.equal(result.status, "preference_disabled");
  assert.equal(environment.sentMessages.length, 0);
});

test("T9: Missing device registrations are handled", async () => {
  const environment = createEnvironment({
    devices: [],
  });

  const result = await environment.deliver();

  assert.equal(result.status, "no_devices");
  assert.equal(result.successCount, 0);
  assert.equal(result.failureCount, 0);
});

test("T10: Disabled device registrations are excluded", async () => {
  const environment = createEnvironment({
    devices: [
      createDevice("device-1", {enabled: false}),
      createDevice("device-2"),
    ],
  });

  const result = await environment.deliver();

  assert.equal(result.status, "sent");
  assert.equal(environment.sentMessages.length, 1);
  assert.equal(environment.sentMessages[0].fid, "device-2");
});

test("T11: Malformed device registrations are excluded", async () => {
  const environment = createEnvironment({
    devices: [
      createDevice("invalid device"),
      createDevice("unsupported-device", {
        platform: "unknown",
      }),
      createDevice("valid-device"),
    ],
  });

  const result = await environment.deliver();

  assert.equal(result.status, "sent");
  assert.equal(environment.sentMessages.length, 1);
  assert.equal(environment.sentMessages[0].fid, "valid-device");
});

test("T12: Multiple registered devices receive delivery attempts",
    async () => {
      const environment = createEnvironment({
        devices: [
          createDevice("device-1"),
          createDevice("device-2"),
          createDevice("device-3"),
        ],
      });

      const result = await environment.deliver();

      assert.equal(result.successCount, 3);
      assert.equal(result.failureCount, 0);

      assert.deepEqual(
          environment.sentMessages.map((message) => message.fid),
          ["device-1", "device-2", "device-3"],
      );
    });

test("T13: Successful delivery metadata is recorded", async () => {
  const environment = createEnvironment();

  const result = await environment.deliver();

  assert.equal(result.status, "sent");

  const notification = environment.notification();

  assert.equal(notification.pushDeliveryStatus, "sent");
  assert.equal(notification.pushSuccessCount, 1);
  assert.equal(notification.pushFailureCount, 0);
  assert.ok(notification.pushAttemptedAt);
  assert.ok(notification.pushCompletedAt);
});

test("T14: Partial delivery failure is recorded correctly", async () => {
  const environment = createEnvironment({
    devices: [
      createDevice("device-1"),
      createDevice("device-2"),
    ],
    sendHandler: async () => [
      successResponse(),
      failureResponse("messaging/server-unavailable"),
    ],
  });

  const result = await environment.deliver();

  assert.equal(result.status, "partial");
  assert.equal(result.successCount, 1);
  assert.equal(result.failureCount, 1);

  assert.equal(
      environment.notification().pushDeliveryStatus,
      "partial",
  );
});

test("T15: Complete delivery failure is recorded correctly", async () => {
  const environment = createEnvironment({
    sendHandler: async () => [
      failureResponse("messaging/server-unavailable"),
    ],
  });

  const result = await environment.deliver();

  assert.equal(result.status, "failed");
  assert.equal(result.successCount, 0);
  assert.equal(result.failureCount, 1);

  assert.equal(
      environment.notification().pushDeliveryStatus,
      "failed",
  );
});

test("T16: Definitively invalid registration is removed", async () => {
  const environment = createEnvironment({
    sendHandler: async () => [
      failureResponse(
          "messaging/registration-token-not-registered",
      ),
    ],
  });

  await environment.deliver();

  assert.equal(
      environment.documents.has(`${DEVICES_PATH}/device-1`),
      false,
  );
});

test("T17: Temporary delivery failure preserves registration", async () => {
  const environment = createEnvironment({
    sendHandler: async () => [
      failureResponse("messaging/server-unavailable"),
    ],
  });

  await environment.deliver();

  assert.equal(
      environment.documents.has(`${DEVICES_PATH}/device-1`),
      true,
  );
});

test("T18: Updated registration is protected from stale cleanup",
    async () => {
      const environment = createEnvironment({
        sendHandler: async (messages, database) => {
          // Simulate a registration refresh during delivery.
          database.write(`${DEVICES_PATH}/device-1`, {
            enabled: true,
            updatedAt: "new-registration-version",
          });

          return [
            failureResponse(
                "messaging/registration-token-not-registered",
            ),
          ];
        },
      });

      await environment.deliver();

      const device = environment.documents.get(
          `${DEVICES_PATH}/device-1`,
      );

      assert.ok(device);
      assert.equal(
          device.updatedAt,
          "new-registration-version",
      );
    });

test("T19: Private notification content is not exposed", async () => {
  const environment = createEnvironment();

  await environment.deliver();

  const message = environment.sentMessages[0];

  assert.equal(
      message.notification.title,
      "New study activity",
  );

  assert.equal(
      message.notification.body,
      "Open FocusNFlow to view your notification.",
  );

  assert.deepEqual(message.data, {
    notificationId: NOTIFICATION_ID,
    recipientId: USER_ID,
    type: PushType.SESSION_INVITATION,
  });

  const payload = JSON.stringify(message);

  assert.equal(payload.includes("Private session title"), false);

  assert.equal(
      payload.includes("Private study session location and time"),
      false,
  );

  assert.equal(payload.includes("Private group name"), false);
  assert.equal(payload.includes(GROUP_ID), false);
  assert.equal(payload.includes("session-1"), false);
});

test("T20: Messaging exceptions are handled safely", async () => {
  const environment = createEnvironment({
    sendHandler: async () => {
      const error = new Error("Temporary messaging failure");

      error.code = "messaging/server-unavailable";

      throw error;
    },
  });

  const result = await environment.deliver();

  assert.equal(result.status, "failed");
  assert.equal(result.successCount, 0);
  assert.equal(result.failureCount, 1);

  assert.equal(
      environment.notification().pushDeliveryStatus,
      "failed",
  );

  assert.equal(
      environment.documents.has(`${DEVICES_PATH}/device-1`),
      true,
  );

  // A repeated trigger must not resend the failed notification.
  const repeated = await environment.deliver();

  assert.equal(repeated.status, "skipped");
  assert.equal(environment.sentMessages.length, 1);
});
