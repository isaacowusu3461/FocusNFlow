const {
  initializeApp,
} = require("firebase-admin/app");

// Initialize Firebase Admin once for all Cloud Functions.
initializeApp();

const {
  onStudySessionCreated,
  onStudySessionUpdated,
} = require("./src/triggers/session_triggers");

const {
  onGroupMessageCreated,
} = require("./src/triggers/message_triggers");

const {
  onStudyResourceUploaded,
} = require("./src/triggers/resource_triggers");

exports.onStudySessionCreated = onStudySessionCreated;

exports.onStudySessionUpdated = onStudySessionUpdated;

exports.onGroupMessageCreated = onGroupMessageCreated;

exports.onStudyResourceUploaded = onStudyResourceUploaded;
