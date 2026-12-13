
const {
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
  setDoc,
  getDoc,
  getDocs,
  updateDoc,
  deleteDoc,
  serverTimestamp,
  Timestamp,
} = require("firebase/firestore");

let environment;

const projectId = "demo-focusnflow";

before(async () => {
  environment = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: fs.readFileSync(
          path.resolve(__dirname, "../../firestore.rules"),
          "utf8",
      ),
    },
  });
});

beforeEach(async () => {
  await environment.clearFirestore();
});

after(async () => {
  if (environment) {
    await environment.cleanup();
  }
});

function database(uid) {
  if (uid === null) {
    return environment.unauthenticatedContext().firestore();
  }

  return environment.authenticatedContext(uid).firestore();
}

function planRef(db, uid = "student-a", id = "plan-1") {
  return doc(db, "users", uid, "study_plans", id);
}

function validPlan(overrides = {}) {
  const now = Date.now();
  const start = now + 3600000;
  const end = start + 3600000;

  return {
    schemaVersion: 1,
    strategy: "intelligent",
    generatedAt: Timestamp.fromMillis(now),
    planningStart: Timestamp.fromMillis(now),
    planningEnd: Timestamp.fromMillis(now + 7 * 86400000),
    blocks: [{
      assignmentId: "assignment-1",
      title: "React Project",
      courseCode: "CSC 6370",
      start: Timestamp.fromMillis(start),
      end: Timestamp.fromMillis(end),
      type: "study",
      explanation: "Scheduled before the deadline.",
    }],
    unscheduledAssignments: [],
    totalRequiredMinutes: 60,
    totalAssignments: 1,
    fullyScheduledAssignments: 1,
    createdAt: serverTimestamp(),
    ...overrides,
  };
}

async function seedPlan() {
  await environment.withSecurityRulesDisabled(
      async (context) => {
        await setDoc(
            planRef(context.firestore()),
            validPlan(),
        );
      },
  );
}

test("T1: Owner can create a valid study plan", async () => {
  await assertSucceeds(
      setDoc(planRef(database("student-a")), validPlan()),
  );
});

test("T2: Owner can save the baseline strategy", async () => {
  await assertSucceeds(
      setDoc(
          planRef(database("student-a")),
          validPlan({strategy: "deadlineFirst"}),
      ),
  );
});

test("T3: Owner can save a partial schedule", async () => {
  await assertSucceeds(
      setDoc(
          planRef(database("student-a")),
          validPlan({
            totalRequiredMinutes: 120,
            fullyScheduledAssignments: 0,
            unscheduledAssignments: [{
              assignmentId: "assignment-1",
              title: "React Project",
              remainingMinutes: 60,
              reason: "insufficientAvailability",
              explanation: "More time is required.",
            }],
          }),
      ),
  );
});

test("T4: Owner can read a saved plan", async () => {
  await seedPlan();

  await assertSucceeds(
      getDoc(planRef(database("student-a"))),
  );
});

test("T5: Owner can list saved plans", async () => {
  await seedPlan();

  await assertSucceeds(
      getDocs(
          collection(
              database("student-a"),
              "users",
              "student-a",
              "study_plans",
          ),
      ),
  );
});

test("T6: Owner can delete a saved plan", async () => {
  await seedPlan();

  await assertSucceeds(
      deleteDoc(planRef(database("student-a"))),
  );
});

test("T7: Owner cannot modify a saved snapshot", async () => {
  await seedPlan();

  await assertFails(
      updateDoc(
          planRef(database("student-a")),
          {strategy: "deadlineFirst"},
      ),
  );
});

test("T8: Another student cannot read a plan", async () => {
  await seedPlan();

  await assertFails(
      getDoc(planRef(database("student-b"))),
  );
});

test("T9: Another student cannot list plans", async () => {
  await seedPlan();

  await assertFails(
      getDocs(
          collection(
              database("student-b"),
              "users",
              "student-a",
              "study_plans",
          ),
      ),
  );
});

test("T10: Another student cannot create a plan", async () => {
  await assertFails(
      setDoc(planRef(database("student-b")), validPlan()),
  );
});

test("T11: Another student cannot delete a plan", async () => {
  await seedPlan();

  await assertFails(
      deleteDoc(planRef(database("student-b"))),
  );
});

test("T12: Another student cannot update a plan", async () => {
  await seedPlan();

  await assertFails(
      updateDoc(
          planRef(database("student-b")),
          {totalRequiredMinutes: 120},
      ),
  );
});

test("T13: Signed-out users cannot read plans", async () => {
  await seedPlan();

  await assertFails(
      getDoc(planRef(database(null))),
  );
});

test("T14: Signed-out users cannot create plans", async () => {
  await assertFails(
      setDoc(planRef(database(null)), validPlan()),
  );
});

test("T15: Invalid strategies are rejected", async () => {
  await assertFails(
      setDoc(
          planRef(database("student-a")),
          validPlan({strategy: "unsupported"}),
      ),
  );
});

test("T16: Unknown schema versions are rejected", async () => {
  await assertFails(
      setDoc(
          planRef(database("student-a")),
          validPlan({schemaVersion: 99}),
      ),
  );
});

test("T17: Additional document fields are rejected", async () => {
  await assertFails(
      setDoc(
          planRef(database("student-a")),
          validPlan({privateExtraField: "unexpected"}),
      ),
  );
});

test("T18: Invalid planning periods are rejected", async () => {
  await assertFails(
      setDoc(
          planRef(database("student-a")),
          validPlan({
            planningEnd: Timestamp.fromMillis(
                Date.now() - 86400000,
            ),
          }),
      ),
  );
});

test("T19: Oversized block arrays are rejected", async () => {
  await assertFails(
      setDoc(
          planRef(database("student-a")),
          validPlan({blocks: Array(501).fill({})}),
      ),
  );
});

test("T20: Negative workload is rejected", async () => {
  await assertFails(
      setDoc(
          planRef(database("student-a")),
          validPlan({totalRequiredMinutes: -60}),
      ),
  );
});

test("T21: Invalid assignment counts are rejected", async () => {
  await assertFails(
      setDoc(
          planRef(database("student-a")),
          validPlan({fullyScheduledAssignments: 2}),
      ),
  );
});

test("T22: Client-controlled creation times are rejected", async () => {
  await assertFails(
      setDoc(
          planRef(database("student-a")),
          validPlan({
            createdAt: Timestamp.fromMillis(1000),
          }),
      ),
  );
});

test("T23: Missing required fields are rejected", async () => {
  const data = validPlan();
  delete data.blocks;

  await assertFails(
      setDoc(planRef(database("student-a")), data),
  );
});

test("T24: Incorrect field types are rejected", async () => {
  await assertFails(
      setDoc(
          planRef(database("student-a")),
          validPlan({totalAssignments: "one"}),
      ),
  );
});

test("T25: Students can create plans in their own accounts", async () => {
  await assertSucceeds(
      setDoc(
          planRef(database("student-b"), "student-b"),
          validPlan(),
      ),
  );
});
