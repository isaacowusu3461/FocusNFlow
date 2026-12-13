
# FocusNFlow — Firebase Services

## Project Information

- Application: FocusNFlow — Campus Study Organizer
- Developer: Isaac Owusu
- Course: CSC 6360 — Mobile App Development
- Semester: Fall 2026
- Firebase Project: focusnflow-ccb7a
- Android Package: com.example.focusnflow
- Repository: https://github.com/isaacowusu3461/FocusNFlow

## 1. Overview

FocusNFlow integrates eight Firebase services to support
authentication, real-time collaboration, resource sharing,
notifications, backend automation, remote feature management,
application analytics, and crash reporting.

Firebase provides the backend infrastructure, while Flutter
and Riverpod manage the application interface, business logic,
and application state.

## 2. Firebase Authentication

Firebase Authentication manages user registration and sign-in.

Implemented features:

- Email and password registration.
- Email and password authentication.
- Google Sign-In.
- Password reset.
- Authentication state monitoring.
- Persistent authentication sessions.
- Authenticated application navigation.
- User profile initialization.
- Account-specific notification registration.

Group ownership and membership provide application-level
authorization for collaborative features.

Group-level authorization is implemented, but a separate
global administrator role is not currently provided.

## 3. Cloud Firestore

Cloud Firestore stores application data and supports
real-time synchronization.

The application stores:

- User profiles and preferences.
- Campus study rooms.
- Study groups and memberships.
- Group messages.
- Collaborative study sessions.
- Shared focus timers.
- Study resource metadata.
- User notifications.
- Notification device registrations.
- Academic assignments.
- Generated and saved study plans.

Firestore security rules enforce authenticated access,
account ownership, and group membership restrictions.

Composite indexes support the application's compound queries.

Campus study room occupancy uses simulated demonstration
data rather than a live university occupancy system.

## 4. Cloud Storage

Cloud Storage supports resource sharing within study groups.

Implemented features:

- PDF, PNG, JPG, JPEG, and TXT uploads.
- Maximum file size validation of 10 MB.
- Upload progress indicators.
- Download progress indicators.
- Transfer cancellation.
- Resource metadata stored in Firestore.
- Membership-based access restrictions.
- Resource deletion by authorized users.
- Error handling and incomplete-transfer cleanup.

The application does not intentionally publish resource
download URLs in its Firestore resource metadata.

## 5. Firebase Cloud Messaging

Firebase Cloud Messaging supports application notifications.

Implemented features:

- Android notification permission management.
- Account-specific device registration.
- Foreground notification handling.
- Background notification handling.
- Notification center integration.
- Unread notification indicators.
- Campus announcement topic subscription.
- Notification preference management.
- Notification deep links.
- Membership verification before protected navigation.

Private notification payloads use limited identifiers rather
than including complete academic messages.

## 6. Cloud Functions

Cloud Functions provide server-side automation for
collaborative application events.

Implemented Firestore-triggered functions:

- onStudySessionCreated
- onStudySessionUpdated
- onGroupMessageCreated
- onResourceUploaded
- onNotificationCreated

These functions generate notification records and support
push notification delivery.

The backend uses deterministic notification identifiers,
membership verification, recipient filtering, and notification
preference checks.

The implementation reduces duplicate notification processing,
but does not guarantee exactly-once push delivery.

## 7. Firebase Remote Config

Firebase Remote Config allows selected application behavior
to be changed without publishing a new application version.

Configured parameters:

| Parameter | Type | Default |
|---|---|---|
| ai_planner_enabled | Boolean | true |
| graduate_optimizer_enabled | Boolean | true |
| resource_sharing_enabled | Boolean | true |
| campus_banner_enabled | Boolean | false |
| campus_banner_message | String | Welcome to FocusNFlow |
| max_optimization_candidates | Number | 24 |

Implemented behavior:

- Live feature availability updates.
- Campus announcement banners.
- Configurable optimization search limits.
- Local configuration defaults.
- Cached configuration activation.
- Configuration validation.
- Safe fallback behavior when fetching fails.

Remote Config feature gates control application availability
at the interface level. They do not replace backend
authorization or Firebase security rules.

Production configuration defaults were restored after testing.

## 8. Firebase Analytics

Firebase Analytics records selected application interactions
to support evaluation of application engagement.

### Custom Events

1. dashboard_viewed
2. study_rooms_viewed
3. study_groups_viewed
4. study_group_joined
5. study_session_created
6. focus_timer_started
7. resource_uploaded
8. ai_planner_viewed
9. study_plan_generated
10. study_plan_saved
11. graduate_optimizer_viewed
12. optimized_plan_generated
13. research_results_viewed
14. notification_center_viewed

### Engagement Funnel

The FocusNFlow AI Study Planning Funnel contains four steps:

1. Dashboard Access — dashboard_viewed
2. AI Planner Access — ai_planner_viewed
3. Plan Generation — study_plan_generated
4. Plan Persistence — study_plan_saved

The funnel is configured as a closed funnel with indirectly
followed steps.

All 14 custom events were verified using Firebase DebugView.

Custom parameters are restricted to predefined values,
numerical counts, durations, strategy names, file types,
and feasibility indicators.

Names, email addresses, message contents, assignment titles,
and resource filenames are not intentionally included in
custom Analytics parameters.

Firebase may still collect standard application and device
diagnostic information.

Standard Analytics reporting is subject to processing delays.
The configured funnel and DebugView verification should not
be interpreted as evidence of actual student adoption or
improved academic performance.

## 9. Firebase Crashlytics

Firebase Crashlytics provides application stability monitoring.

Implemented features:

- Global Flutter error reporting.
- Platform-level uncaught error reporting.
- Centralized non-fatal reporting service.
- Predefined diagnostic categories.
- Sanitized custom exception messages.
- Diagnostic operation logs.
- Diagnostic custom keys.
- Controlled fatal and non-fatal testing.

The following custom keys are used:

- feature_category
- feature_operation

Controlled crash testing was enabled using:

    flutter build apk --release \
      --dart-define=ENABLE_CRASHLYTICS_TEST=true

Both fatal and non-fatal reports were verified in the
Firebase Crashlytics dashboard.

The normal release APK was rebuilt without the diagnostic
flag after testing. Intentional crash controls are disabled
in the normal application build.

Custom non-fatal reports sanitize exception messages.
Automatically collected diagnostics and global fatal error
handlers are not covered by the same sanitization mechanism.

## 10. Testing Summary

The cumulative automated test results through Commit 16,
Phase 4, are:

| Test Category | Passed |
|---|---:|
| Flutter automated tests | 815 |
| Backend unit tests | 95 |
| Firebase Emulator integration tests | 75 |
| Total | 985 |

One opt-in research evaluation export test is intentionally
skipped during the normal Flutter regression suite.

Commit 16 feature-specific automated tests:

| Feature | Tests Passed |
|---|---:|
| Remote Config configuration | 40 |
| Remote Config integration | 22 |
| Firebase Analytics | 48 |
| Firebase Crashlytics | 40 |
| Total | 150 |

Commit 16 feature-specific manual tests:

| Feature | Tests Passed |
|---|---:|
| Remote Config | 30 |
| Firebase Analytics | 25 |
| Firebase Crashlytics | 20 |
| Total | 75 |

The Flutter analyzer reported no issues after corrections.

## 11. Evidence

Firebase dashboard and application evidence is maintained
in the following directory:

    docs/evidence/

The evidence demonstrates deployed Firebase services,
application integration, notification delivery, remote
configuration changes, Analytics event delivery, and
Crashlytics reporting.

Screenshots are collected using development test accounts.

## 12. Privacy and Security

FocusNFlow uses Firebase Authentication, Firestore security
rules, Storage security rules, and application-level
authorization to protect academic information.

Analytics parameters and custom Crashlytics diagnostics
are restricted to reduce unnecessary collection of private
academic content.

Firebase security rules remain the primary authorization
mechanism for protected backend data.

The application does not claim complete anonymity or
independent security certification.

## 13. Conclusion

FocusNFlow integrates eight Firebase services into a single
Flutter application.

The services support authentication, real-time academic
collaboration, resource sharing, automated notifications,
remote feature management, engagement monitoring, and
application stability reporting.

Automated testing, manual testing, Firebase Emulator testing,
and Firebase dashboard verification provide evidence of the
implemented functionality.
