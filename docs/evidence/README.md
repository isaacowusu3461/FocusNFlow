
# FocusNFlow — Firebase Implementation Evidence

## Overview

This directory contains selected screenshots collected during the
development and final verification of FocusNFlow.

The screenshots provide supporting evidence of Firebase configuration,
database integration, backend execution, resource metadata, and
application analytics.

Additional implementation and testing information is available in
the project README, TEST_LOG, Firebase services documentation,
and security audit.

## 1. Firebase Authentication

Email/password and Google authentication providers are enabled.

![Authentication Providers](auth_providers.png)

Two accounts were registered for testing authentication and
group collaboration.

![Registered Users](auth_users.png)

## 2. Cloud Firestore

The study rooms collection stores structured information about
campus study spaces, including capacity, amenities, occupancy,
availability, and location information.

Room occupancy information uses simulated data rather than
a live university occupancy system.

![Firestore Collections](firestore_collections.png)

## 3. Resource Sharing

The application supports uploading academic resources through
Firebase Storage and recording their associated metadata in
Cloud Firestore.

The following screenshot shows a PNG resource metadata document,
including its filename, content type, size, uploader, and storage path.

![Resource Metadata](storage_resources.png)

This screenshot demonstrates the Firestore metadata associated
with the resource rather than the Storage bucket itself.

## 4. Cloud Functions

FocusNFlow uses second-generation Firebase Cloud Functions
to process application events.

The deployed functions shown include:

- onStudySessionCreated
- onStudySessionUpdated
- onGroupMessageCreated
- onNotificationCreated

![Deployed Cloud Functions](functions_deployed.png)

The group message function was verified by sending messages
in a study group containing two members.

Two successful executions each created one notification,
with zero skipped notifications.

![Cloud Function Execution](functions_execution.png)

## 5. Firebase Remote Config

Six configuration parameters were published to support
remote feature management.

| Parameter | Default Value |
|---|---|
| ai_planner_enabled | true |
| graduate_optimizer_enabled | true |
| resource_sharing_enabled | true |
| campus_banner_enabled | false |
| campus_banner_message | Welcome to FocusNFlow |
| max_optimization_candidates | 24 |

![Remote Config Parameters](remote_config_console.png)

The screenshot demonstrates published configuration values.
Live feature activation is verified separately through
application testing and demonstration.

## 6. Firebase Analytics

Firebase Analytics records application interaction events
to support engagement analysis.

The DebugView screenshot shows custom events including:

- dashboard_viewed
- study_groups_viewed
- study_rooms_viewed

![Analytics DebugView](analytics_debugview.png)

## 7. Additional Verification

The selected screenshots are supplemented by source code,
automated tests, manual verification, and application demonstrations.

Firebase Cloud Messaging and Crashlytics implementation details
are documented separately in the Firebase services documentation.

## 8. Related Documentation

- [Project README](../../README.md)
- [Testing Log](../../TEST_LOG.md)
- [Firebase Services](../firebase/FIREBASE_SERVICES.md)
- [Security Audit](../SECURITY_AUDIT.md)
- [Performance Report](../PERFORMANCE_REPORT.md)
- [Requirements Audit](../REQUIREMENTS_AUDIT.md)
- [AI Usage Log](../../AI_Usage_Log.md)

## Conclusion

These screenshots provide selected supporting evidence of
FocusNFlow's Firebase integration and backend functionality.

They complement the automated testing records, implementation
documentation, research evaluation, and final application
demonstration.
