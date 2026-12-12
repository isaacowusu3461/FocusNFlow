const {initializeApp} = require("firebase-admin/app");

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

const {
  onNotificationCreated,
} = require("./src/triggers/notification_triggers");

module.exports = {
  onStudySessionCreated,
  onStudySessionUpdated,
  onGroupMessageCreated,
  onStudyResourceUploaded,
  onNotificationCreated,
};
