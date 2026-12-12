const {
  initializeApp,
  applicationDefault,
} = require("firebase-admin/app");

const {getMessaging} = require("firebase-admin/messaging");

const {
  buildCampusAnnouncement,
} = require("../src/utils/push_utils");

const PROJECT_ID = "focusnflow-ccb7a";

function getArgument(name) {
  const index = process.argv.indexOf(name);

  if (index === -1) {
    return null;
  }

  return process.argv[index + 1] || null;
}

async function main() {
  const title = getArgument("--title");
  const body = getArgument("--body");

  const apply = process.argv.includes("--apply");

  const confirmProject = getArgument("--confirm-project");

  const message = buildCampusAnnouncement(title, body);

  console.log("FocusNFlow Campus Announcement");
  console.log("--------------------------------");
  console.log(`Project: ${PROJECT_ID}`);
  console.log(`Topic: ${message.topic}`);
  console.log(`Title: ${message.notification.title}`);
  console.log(`Body: ${message.notification.body}`);

  // Default to preview mode to prevent accidental broadcasts.
  if (!apply) {
    console.log("\nDRY RUN: No notification was sent.");
    console.log("Use --apply and --confirm-project to send.");
    return;
  }

  if (confirmProject !== PROJECT_ID) {
    throw new Error(
        "Project confirmation is missing or incorrect.",
    );
  }

  if (process.env.FUNCTIONS_EMULATOR === "true" ||
      process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error(
        "Campus announcements cannot be sent from the emulator.",
    );
  }

  initializeApp({
    credential: applicationDefault(),
    projectId: PROJECT_ID,
  });

  const messageId = await getMessaging().send(message);

  console.log("\nAnnouncement accepted by Firebase Messaging.");
  console.log(`Message ID: ${messageId}`);
}

main().catch((error) => {
  console.error("Announcement failed:", error.message);
  process.exitCode = 1;
});
