# FocusNFlow — Final Testing Log

## Project Information

- Project: FocusNFlow — Campus Study Organizer
- Developer: Isaac Owusu
- Course: CSC 6360 — Mobile App Development
- Institution: Georgia State University
- Academic Track: Graduate
- Project Type: Individual
- Testing Period: November 22 – December 13, 2026
- Final Testing Date: December 13, 2026
- Application Version: 1.0.0

## 1. Testing Overview

FocusNFlow was developed incrementally through 18 planned
development milestones.

Each implementation milestone included appropriate automated
tests, manual verification, backend checks, security checks,
or regression testing.

Testing focused on functionality, reliability, data integrity,
authorization, error handling, accessibility, and scheduling
correctness.

This consolidated testing log records the confirmed development
checkpoints and final testing results.

Repeated regression runs are not counted as additional unique
automated tests.

## 2. Final Testing Summary

| Test Category | Passed | Failed |
|---|---:|---:|
| Flutter automated tests | 815 | 0 |
| Backend unit tests | 95 | 0 |
| Firebase emulator integration tests | 75 | 0 |
| Total automated tests | 985 | 0 |

One optional research evaluation export test was intentionally
skipped during standard regression testing.

All executed automated tests passed.

The final test counts represent the confirmed regression suite,
not the sum of repeated intermediate test executions.

## 3. Testing Environment

| Component | Environment |
|---|---|
| Operating system | macOS |
| Development computer | MacBook Pro, Apple Silicon |
| Flutter | 3.47.2 |
| Dart | 3.13.2 |
| Android emulator | ARM64 |
| Android test environment | API 37 emulator |
| Node.js | 24 |
| Firebase CLI | 15.35.0 |
| FlutterFire CLI | 1.5.0 |
| Firebase project | focusnflow-ccb7a |
| Android package | com.example.focusnflow |

Testing tools included Flutter Test, Dart analysis, Node.js
testing tools, Firebase Emulator Suite, Android Emulator,
Firebase Console, and Git.

## 4. Testing Methodology

The testing process included:

1. Unit testing of application logic.
2. Flutter widget and state management testing.
3. Backend function testing.
4. Firebase emulator integration testing.
5. Manual Android application testing.
6. Authentication and authorization testing.
7. Normal, boundary, and failure scenario testing.
8. Scheduling and optimization evaluation.
9. Performance and accessibility verification.
10. Regression testing after implementation milestones.
11. Android release build verification.
12. Production Firebase behavior verification.

## 5. Commit 1 — Initial Project Setup

Date: November 22, 2026

Commit: 3c30298

### Implementation

- Flutter project initialization.
- Initial application structure.
- Development environment configuration.
- Git repository setup.
- Initial application execution.

### Testing Coverage

- Flutter environment availability.
- Dependency installation.
- Application compilation.
- Emulator connectivity.
- Initial application launch.
- Repository initialization.

### Result

- Setup checks passed: 6/6
- Status: PASS

## 6. Commit 2 — Firebase Configuration

Date: December 4, 2026

Commit: 486d5ef

### Implementation

- Firebase project configuration.
- Android application registration.
- FlutterFire configuration.
- Firebase initialization.
- Initial cloud service connectivity.

### Testing Coverage

- Firebase dependency installation.
- Firebase configuration availability.
- Android application registration.
- Firebase initialization.
- Application startup.
- Firebase connectivity.
- Configuration validation.
- Initial runtime verification.

### Result

- Configuration checks passed: 8/8
- Status: PASS

## 7. Commit 3 — Email Authentication

Date: December 4, 2026

Commit: bed05ea

### Implementation

- Email and password registration.
- Email and password login.
- Authentication state management.
- Persistent user profiles.
- Authentication error handling.

### Testing Coverage

- Valid account registration.
- Invalid registration information.
- Existing account handling.
- Valid authentication.
- Invalid credentials.
- Empty input validation.
- User profile creation.
- Authentication persistence.
- Session management.
- Logout.
- Authentication error feedback.

### Result

- Manual tests passed: 12/12
- Status: PASS

## 8. Commit 4 — Google Sign-In and Recovery

Date: December 7, 2026

Commit: 47694f5

### Implementation

- Google Sign-In.
- Password recovery.
- Authentication provider integration.
- Authentication recovery behavior.

### Testing Coverage

- Successful Google authentication.
- Google account profile initialization.
- Cancelled authentication.
- Authentication error handling.
- Password recovery.
- Invalid recovery input.
- Authentication persistence.

### Result

- Manual tests passed: 8/8
- Status: PASS

## 9. Commit 5 — Dashboard and Student Profiles

Date: December 8, 2026

Commit: 5be297e

### Implementation

- Personalized dashboard.
- Primary application navigation.
- Student profile management.
- Course management.
- Study availability preferences.
- Profile persistence.

### Testing Coverage

- Dashboard rendering.
- Personalized greeting.
- Navigation between application screens.
- Profile loading.
- Profile updates.
- Course input validation.
- Study availability validation.
- Preference persistence.
- Error and loading states.

### Result

- Manual tests passed: 15/15
- Status: PASS

## 10. Commit 6 — Study Room Discovery

Date: December 10, 2026

Commit: 6fa8711

### Implementation

- Study room Firestore collection.
- Room discovery.
- Occupancy indicators.
- Room filtering.
- Room availability.
- Simulated occupancy information.
- Map-based room discovery.

### Testing Coverage

- Room information loading.
- Capacity and occupancy display.
- Available room status.
- Nearly full room status.
- Full room status.
- Unavailable room status.
- Stale occupancy handling.
- Unknown occupancy handling.
- Room filtering.
- Map display.
- Error handling.

### Result

- Manual tests passed: 15/15
- Status: PASS

### Limitation

Room occupancy information is simulated rather than obtained
from an official university occupancy system.

## 11. Commit 7 — Study Groups

Date: December 10, 2026

Commit: ae4f5c7

### Implementation

- Course-based study groups.
- Group creation.
- Group discovery.
- Group membership management.
- Transaction-based membership updates.
- Owner and member authorization.

### Testing Coverage

- Valid group creation.
- Invalid group information.
- Group discovery.
- Group joining.
- Duplicate membership prevention.
- Group capacity restrictions.
- Member departure.
- Owner restrictions.
- Member removal.
- Unauthorized operation handling.
- Membership persistence.

### Result

- Manual tests passed: 20/20
- Status: PASS

## 12. Commit 8 — Real-Time Messaging

Date: December 10, 2026

Commit: 28c5d7b

### Implementation

- Group messaging.
- Firestore real-time message updates.
- Message ordering.
- Message deletion.
- Offline message handling.
- Membership-based authorization.

### Testing Coverage

- Valid message submission.
- Empty message validation.
- Message ordering.
- Real-time updates.
- Message history.
- Message deletion.
- Unauthorized message access.
- Membership restrictions.
- Pending message handling.
- Offline and reconnection behavior.

### Result

- Manual tests passed: 20/20
- Status: PASS

## 13. Commit 9 — Study Session Coordination

Date: December 10, 2026

Commit: 886593a

### Implementation

- Study session proposals.
- Session participation responses.
- Session revision.
- Session cancellation.
- Scheduling conflict detection.
- Real-time calendar integration.

### Testing Coverage

- Valid session creation.
- Invalid date and time validation.
- Session participation.
- Session acceptance.
- Session rejection.
- Session revision.
- Session cancellation.
- Scheduling conflict detection.
- Calendar updates.
- Unauthorized session operations.
- Session persistence.

### Result

- Manual tests passed: 25/25
- Status: PASS

## 14. Commit 10 — Individual and Shared Focus Timers

Date: December 11, 2026

Commit: b0741c9

### Implementation

- Individual focus timer.
- Shared group focus timer.
- Preset durations.
- Custom durations.
- Server timestamp-based synchronization.
- Authorized timer control.

### Testing Coverage

- Timer initialization.
- Preset duration selection.
- Custom duration validation.
- Start operation.
- Pause operation.
- Resume operation.
- Reset operation.
- Timer completion.
- Shared state synchronization.
- Authorization restrictions.
- Reconnection behavior.
- Invalid duration handling.

### Result

- Manual tests passed: 30/30
- Status: PASS

## 15. Commit 11 — Firebase Storage Resource Sharing

Date: December 11, 2026

Commit: 2084008

### Implementation

- Academic resource uploads.
- Resource downloads.
- Transfer progress.
- Transfer cancellation.
- Firestore resource metadata.
- File type validation.
- File size validation.
- Membership-based resource access.

### Testing Coverage

- Firebase Storage initialization.
- Supported file uploads.
- Unsupported file rejection.
- Maximum file size validation.
- Upload progress.
- Download progress.
- Transfer cancellation.
- Resource metadata persistence.
- Resource deletion.
- Unauthorized access rejection.
- Network failure handling.
- Resource cleanup.

### Result

- Firebase Storage setup checks passed: 6/6
- Manual resource-sharing tests passed: 35/35
- Status: PASS

## 16. Commit 12 — Cloud Functions

Date: December 11, 2026

Commit: 8cf308d

### Implementation

- Automated backend event processing.
- Study session notification generation.
- Group message notification generation.
- Recipient validation.
- Deterministic notification identifiers.
- Backend error handling.

### Testing Coverage

- Notification generation.
- Notification type validation.
- Eligible recipient selection.
- Sender exclusion.
- Duplicate notification prevention.
- Session creation processing.
- Session update processing.
- Group message processing.
- Invalid input handling.
- Firebase emulator integration.
- Backend authorization behavior.

### Automated Testing Checkpoint

| Category | Passed |
|---|---:|
| Flutter automated tests | 210 |
| Backend unit tests | 50 |
| Firebase emulator integration tests | 30 |
| Total | 290 |

### Result

- Automated tests passed: 290
- Status: PASS

## 17. Commit 13 — Firebase Cloud Messaging

Date: December 12, 2026

Commit: 24f9b2b

### Implementation

- Firebase Cloud Messaging integration.
- Device registration.
- Account-aware notification lifecycle.
- Notification preferences.
- Notification center.
- Campus announcement topic.
- Authenticated notification navigation.
- Secure device cleanup.

### Testing Coverage

- Messaging initialization.
- Notification permission handling.
- Device registration.
- Notification preferences.
- Notification document handling.
- Notification recipient validation.
- Authenticated navigation.
- Invalid destination handling.
- Account switching.
- Device registration cleanup.
- Backend notification processing.

### Result

- Implemented notification test suites passed.
- Regression testing passed.
- Status: PASS

Production push delivery behavior is distinguished from successful
backend notification document creation.

## 18. Commit 14 — Intelligent AI Study Planner

Date: December 13, 2026

Commit: da77f2b

### Implementation

- Assignment management.
- Assignment deadlines and durations.
- Difficulty estimates.
- Prerequisite relationships.
- Study availability.
- Existing study commitments.
- Deadline-first baseline.
- Intelligent scheduling.
- Study plan persistence.

### Testing Coverage

- Assignment creation.
- Assignment updates.
- Assignment deletion.
- Invalid assignment handling.
- Prerequisite validation.
- Deadline validation.
- Availability constraints.
- Existing commitment constraints.
- Daily workload limits.
- Recovery break handling.
- Schedule generation.
- Feasibility evaluation.
- Unscheduled workload reporting.
- Saved plan persistence.
- User-specific data authorization.

### Result

- Scheduling test suites passed.
- Assignment and persistence tests passed.
- Regression testing passed.
- Status: PASS

## 19. Commit 15 — Graduate Study Optimization

Date: December 13, 2026

Commit: 5f72650

### Implementation

- Bounded candidate schedule generation.
- Constraint validation.
- Candidate evaluation.
- Baseline comparison.
- Intelligent strategy comparison.
- Optimized schedule selection.
- Research evaluation dataset.
- Interactive research results.

### Testing Coverage

- Candidate generation.
- Candidate limit enforcement.
- Constraint violation detection.
- Feasible candidate selection.
- Baseline fallback.
- Deadline risk evaluation.
- Workload imbalance evaluation.
- Difficulty-weighted imbalance evaluation.
- Peak daily workload evaluation.
- Conflicting deadline handling.
- Recovery break enforcement.
- Missing availability handling.
- Unscheduled workload reporting.
- Research dataset consistency.
- Research result reproducibility.

### Automated Testing Checkpoint

| Category | Passed |
|---|---:|
| Flutter automated tests | 665 |
| Backend unit tests | 95 |
| Firebase emulator integration tests | 75 |
| Total | 835 |

### Additional Verification

- Manual graduate feature tests: 35 passed.
- Documentation consistency checks: 15 passed.
- Android APK build verification: Passed.

### Result

- Automated tests passed: 835
- Status: PASS

## 20. Graduate Research Evaluation Results

The graduate optimization engine was evaluated using a fixed
synthetic dataset.

### Dataset

| Metric | Result |
|---|---:|
| Scenarios | 20 |
| Assignments | 49 |
| Required workload | 7,710 minutes |
| Candidates evaluated | 428 |
| Feasible candidates | 350 |
| Rejected candidates | 78 |

### Selected Schedule Results

| Metric | Result |
|---|---:|
| Feasible scenarios | 20/20 |
| Improved scenarios | 13/20 |
| Matched baseline scenarios | 7/20 |
| Worse scenarios | 0/20 |
| Constraint violations | 0 |
| Average optimization runtime | 4.11 ms |

### Comparative Results

| Metric | Baseline | Intelligent | Optimized |
|---|---:|---:|---:|
| Scheduled workload (min) | 5925 | 5925 | 5925 |
| Unscheduled workload (min) | 1785 | 1785 | 1785 |
| Fully scheduled assignments | 38 | 33 | 38 |
| Deadline risk | 0.2755 | 0.3452 | 0.2755 |
| Workload imbalance | 45.80 | 46.10 | 16.90 |
| Difficulty-weighted imbalance | 101.28 | 101.39 | 38.62 |
| Peak daily workload | 130.53 | 130.79 | 80.53 |
| Constraint violations | 0 | 0 | 0 |

### Observed Improvements

- Workload imbalance reduction: 63.09%.
- Difficulty-weighted imbalance reduction: 61.87%.
- Peak daily workload reduction: 38.31%.
- Baseline deadline risk maintained.
- Baseline scheduled workload maintained.
- Zero selected constraint violations.

### Evaluation Conclusion

The graduate optimizer improved workload distribution while
maintaining baseline scheduled workload, deadline risk,
and feasibility.

The evaluation does not establish improved academic performance
or medical benefits.

The dataset is synthetic, and the measured runtime is specific
to the development computer.

## 21. Commit 16 — Remote Config, Analytics and Crashlytics

Date: December 13, 2026

Commit: dc17574

### Phase 16.1 — Remote Config

Implemented features:

- Remote configuration initialization.
- Local default configuration.
- Feature availability controls.
- Campus announcement configuration.
- Optimization candidate limit configuration.
- Configuration validation.
- Remote update handling.

Testing results:

| Test Category | Passed |
|---|---:|
| Application configuration unit tests | 40 |
| Remote Config integration tests | 22 |
| Manual verification checks | 30 |

Status: PASS

### Phase 16.2 — Firebase Analytics

Implemented features:

- Fourteen custom Analytics events.
- Event parameter validation.
- Privacy-aware event parameters.
- Application feature engagement tracking.
- AI Study Planning engagement funnel.

Testing results:

| Test Category | Passed |
|---|---:|
| Analytics service automated tests | 48 |
| Manual verification checks | 25 |

Status: PASS

Analytics DebugView verification was performed.

The engagement funnel was configured. Fully processed funnel
results are not independently established by the final screenshots.

### Phase 16.3 — Firebase Crashlytics

Implemented features:

- Fatal error reporting.
- Non-fatal error reporting.
- Diagnostic context.
- Controlled diagnostic crash functionality.
- Release build protection.

Testing results:

| Test Category | Passed |
|---|---:|
| Crashlytics automated tests | 40 |
| Manual verification checks | 20 |

Status: PASS

Controlled diagnostic testing was performed during development.

The normal application build excludes the controlled crash feature.

### Final Commit 16 Regression

| Category | Passed |
|---|---:|
| Flutter automated tests | 815 |
| Backend unit tests | 95 |
| Firebase emulator integration tests | 75 |
| Total | 985 |

Additional verification:

- Release smoke checks: 10 passed.
- Final integration checks: 13 passed.
- Optional research export test: Intentionally skipped.

Status: PASS

## 22. Commit 17 — Security, Performance and Final Regression

Date: December 13, 2026

Commit: 33b7cfe

### Security Verification

Testing included:

- Authentication restrictions.
- Personal document ownership.
- Group membership authorization.
- Group owner permissions.
- Unauthorized message access.
- Unauthorized session operations.
- Unauthorized timer operations.
- Unauthorized resource access.
- Device registration ownership.
- Notification recipient restrictions.
- Input validation.
- Default-deny security rules.

### Security and Quality Results

| Verification Category | Passed |
|---|---:|
| Security audit checks | 12 |
| Firebase authorization scenarios | 30 |
| Performance checks | 15 |
| Resource management checks | 5 |
| Accessibility checks | 15 |
| Requirements review checks | 12 |
| Total | 89 |

### Final Regression

| Category | Passed | Failed |
|---|---:|---:|
| Flutter automated tests | 815 | 0 |
| Backend unit tests | 95 | 0 |
| Firebase emulator integration tests | 75 | 0 |
| Total | 985 | 0 |

Additional final verification checks: 14 passed.

Status: PASS

## 23. Commit 18 — Final Documentation and Submission

Date: December 13, 2026

### Final Preparation

The final project preparation included:

- README documentation.
- Consolidated testing log.
- AI transparency documentation.
- Security audit documentation.
- Performance documentation.
- Requirements audit.
- Graduate research documentation.
- Milestones and Scope Delivery report.
- Firebase implementation evidence.
- GitHub development history evidence.
- Final PowerPoint presentation.
- Presentation recording.
- Android APK preparation.
- Final application verification.

### Final Verification Result

The developer confirmed that all final executed tests passed.

The previously recorded automated test total remains 985.

No additional unique automated tests are claimed for repeated
regression executions.

Status: PASS

## 24. Final Issue Resolution

### Issue 1 — Secure Logout Failure

Date: December 13, 2026

#### Observed Behavior

The application displayed an error when attempting to sign out:

Unable to securely unregister this device. Check your internet
connection and try signing out again.

#### Investigation

Temporary diagnostic logging was used to identify the failing
operation in the notification cleanup process.

The investigation identified a native Firebase Messaging
installation registration configuration issue.

#### Root Cause

The Android application manifest did not contain the required
Firebase Messaging Installation ID API opt-in configuration.

#### Resolution

The following metadata was added inside the Android application
manifest:

```xml
<meta-data
    android:name="firebase_messaging_installation_id_enabled"
    android:value="true" />
```

The correction enabled the required installation registration
and unregistration behavior.

Existing Firestore authorization rules and secure logout
requirements were preserved.

#### Verification

- Logout failure investigated.
- Native configuration issue identified.
- Android manifest corrected.
- Application logout restored.
- Final application testing confirmed.

Status: RESOLVED

### Issue 2 — Shared Focus Timer Connectivity Failure

Date: December 13, 2026

#### Observed Behavior

The application displayed the following messages:

Unable to update the focus timer. Try again.

Connection unavailable. Shared timer controls require an
internet connection.

#### Investigation

Android emulator network diagnostics and Firebase logs were
reviewed.

The logs showed errors including:

- UnknownHostException.
- Firestore UNAVAILABLE.
- DNS hostname resolution failure.
- Connection timeout.
- Network packet loss.

#### Root Cause

The Android emulator experienced DNS and network connectivity
problems.

The observed failure was not identified as a Firestore
authorization rejection.

#### Resolution

The emulator network connection was restored.

No application logic or Firestore security rule changes were
required for this issue.

#### Verification

The shared focus timer successfully started after network
connectivity was restored.

The application displayed an appropriate connection failure
message instead of reporting an unsuccessful timer update
as successful.

The developer subsequently confirmed final testing completion.

Status: RESOLVED

## 25. Production Cloud Functions Verification

Date: December 13, 2026

Production group message processing was verified using Firebase
Cloud Functions execution logs.

### Observed Results

| Execution Time (UTC) | Notifications Created | Skipped |
|---|---:|---:|
| 22:22:12 | 1 | 0 |
| 22:32:27 | 1 | 0 |

Both executions reported successful group notification
processing.

The observed results establish successful backend notification
document generation.

They do not independently establish delivery of the associated
push notifications to receiving devices.

Status: PASS

## 26. Normal, Boundary and Failure Testing

### Normal Scenarios

- Successful account registration.
- Successful authentication.
- Profile updates.
- Study group creation and membership.
- Group message submission.
- Study session coordination.
- Shared timer operation.
- Academic resource upload and download.
- Assignment management.
- Study plan generation.
- Graduate schedule optimization.

### Boundary Scenarios

- Group capacity restrictions.
- Invalid timer durations.
- Maximum resource file size.
- Invalid assignment durations.
- Assignment deadlines.
- Limited study availability.
- Daily study limits.
- Recovery break requirements.
- Maximum optimization candidate count.
- Conflicting scheduling constraints.

### Failure Scenarios

- Invalid authentication credentials.
- Unauthorized document access.
- Unauthorized group operations.
- Unsupported resource file types.
- Network connection failures.
- Invalid session time ranges.
- Insufficient scheduling availability.
- Infeasible workload requests.
- Notification registration failures.
- Native Android configuration errors.

### Result

Normal, boundary, and failure behavior was covered through
automated testing and manual verification.

All executed final tests were reported as passed.

## 27. Firebase Services Verification

| Firebase Service | Verification Coverage |
|---|---|
| Authentication | Registration, login, Google Sign-In, recovery, logout |
| Firestore | Real-time data, persistence, security rules |
| Storage | File transfer, validation, access restrictions |
| Cloud Messaging | Device lifecycle, notification handling, navigation |
| Cloud Functions | Automated event processing and notification creation |
| Remote Config | Configuration defaults, feature gates, candidate limits |
| Analytics | Custom events, parameter validation, DebugView |
| Crashlytics | Fatal and non-fatal diagnostic reporting |

All eight services are integrated into the application.

Selected screenshots document configuration and observed
implementation behavior.

The screenshots alone do not independently verify live FCM
delivery, remote parameter activation, populated Analytics
funnel results, or crash symbolication.

## 28. Implementation Evidence

The following screenshots are included in the project evidence
directory.

| File | Evidence |
|---|---|
| auth_providers.webp | Firebase authentication providers |
| auth_users.webp | Firebase test user accounts |
| firestore_collections.webp | Firestore application collections |
| storage_resources.webp | Firestore resource metadata |
| functions_deployed.webp | Deployed Cloud Functions |
| functions_execution.webp | Successful production function executions |
| remote_config_console.webp | Published Remote Config parameters |
| analytics_debugview.webp | Observed Analytics events |
| github_early_milestones.png | Early and intermediate development history |
| github_final_milestones.png | Advanced and final development history |

The resource metadata screenshot documents the associated
Firestore record rather than independently verifying the
binary file stored in Firebase Storage.

Evidence directory:

[docs/evidence](docs/evidence/)

## 29. Dated Development Milestones

| Milestone | Date | Commit |
|---:|---|---|
| 1 | Nov 22, 2026 | 3c30298 |
| 2 | Dec 4, 2026 | 486d5ef |
| 3 | Dec 4, 2026 | bed05ea |
| 4 | Dec 7, 2026 | 47694f5 |
| 5 | Dec 8, 2026 | 5be297e |
| 6 | Dec 10, 2026 | 6fa8711 |
| 7 | Dec 10, 2026 | ae4f5c7 |
| 8 | Dec 10, 2026 | 28c5d7b |
| 9 | Dec 10, 2026 | 886593a |
| 10 | Dec 11, 2026 | b0741c9 |
| 11 | Dec 11, 2026 | 2084008 |
| 12 | Dec 11, 2026 | 8cf308d |
| 13 | Dec 12, 2026 | 24f9b2b |
| 14 | Dec 13, 2026 | da77f2b |
| 15 | Dec 13, 2026 | 5f72650 |
| 16 | Dec 13, 2026 | dc17574 |
| 17 | Dec 13, 2026 | 33b7cfe |

The first 17 milestones are supported by dated GitHub
commit history.

The final documentation milestone is recorded separately
through the final repository commit.

### Intermediate Automated Testing Checkpoints

| Checkpoint | Flutter | Backend | Emulator | Total |
|---|---:|---:|---:|---:|
| Cloud Functions | 210 | 50 | 30 | 290 |
| Graduate Optimization | 665 | 95 | 75 | 835 |
| Firebase Monitoring Integration | 815 | 95 | 75 | 985 |
| Final Regression | 815 | 95 | 75 | 985 |

These are cumulative checkpoints and must not be added together.

## 30. Reproducible Testing Commands

### Flutter Analysis

```bash
flutter analyze
```

### Flutter Automated Tests

```bash
flutter test
```

### Backend Unit Tests

```bash
cd functions
npm test
cd ..
```

### Firebase Emulator Integration Tests

```bash
firebase emulators:exec \
  --only auth,firestore,functions,storage \
  --project demo-focusnflow \
  "npm --prefix functions run test:integration"
```

### Graduate Research Evaluation

```bash
RUN_GRADUATE_EVALUATION=1 \
flutter test test/run_graduate_evaluation_test.dart
```

### Production Cloud Functions Logs

```bash
firebase functions:log \
  --only onGroupMessageCreated \
  --project focusnflow-ccb7a \
  --lines 4
```

### Android Release Build

```bash
flutter clean
flutter pub get
flutter build apk --release
```

### Android APK Installation

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

### Git Whitespace Validation

```bash
git diff --check
```

### Development History Export

```bash
git log --reverse \
  --date=iso-local \
  --pretty=format:'%h | %ad | %an | %s' \
  > docs/evidence/commit_history.txt
```

## 31. Final Android APK Verification

The final working Android APK is provided separately through
iCollege.

Final application testing covered the implemented application
features and the corrections identified during final preparation.

The normal application build excludes controlled Crashlytics
diagnostic crash functionality.

The Android application requires internet connectivity for
Firebase-backed features.

Final application testing result: PASS

## 32. Final Presentation Evidence

The final presentation includes:

- Project motivation.
- Proposal commitments.
- Wireframe and application navigation.
- System architecture.
- Database design.
- Firebase integration.
- Working application demonstration.
- Featured AI Logic.
- Graduate optimization.
- Research evaluation.
- Security and testing.
- Individual contributions.
- Responsible AI usage.
- Project limitations.

### Required Graduate Questions

| Question ID | Topic | Presenter |
|---|---|---|
| FOC-G1 | Personalized scheduling and baseline evaluation | Isaac Owusu |
| FOC-G2 | Conflicting constraints and recovery | Isaac Owusu |
| GR-07 | Testing and engineering rigor | Isaac Owusu |

### Presentation Video

https://www.youtube.com/watch?v=s8ZtHRO0YAU

### Presentation Slides

https://docs.google.com/presentation/d/1Iu9qke_jbFIocUzeRpaM-c3Us2FEub416hCqeB39mVE/edit?slide=id.p20#slide=id.p20

### GitHub Repository

https://github.com/isaacowusu3461/FocusNFlow

## 33. Testing Limitations

The following limitations remain relevant when interpreting
the testing results:

- Most mobile application testing was conducted using an
  Android emulator.
- Campus room occupancy information is simulated.
- Graduate research evaluation uses synthetic scenarios.
- Physical-device performance benchmarking was not conducted.
- Large-scale production load testing was not conducted.
- Scheduling improvements do not establish improved grades.
- Difficulty and recovery are non-medical estimates.
- Cross-group conflict checking is not globally atomic.
- Push notification delivery is not guaranteed exactly once.
- External network availability affects cloud-backed features.
- The optional research export test is excluded from standard
  regression testing.
- Selected Firebase screenshots do not independently establish
  every production runtime behavior.

These limitations do not invalidate the observed test results.

They define the boundaries of the completed verification.

## 34. Final Test Results

| Category | Final Result |
|---|---|
| Flutter automated testing | 815 passed |
| Backend unit testing | 95 passed |
| Firebase emulator integration testing | 75 passed |
| Total automated tests | 985 passed |
| Failed automated tests | 0 |
| Graduate evaluation | 20/20 feasible scenarios |
| Graduate selected constraint violations | 0 |
| Security and quality verification | 89 checks passed |
| Final regression | Passed |
| Secure logout correction | Resolved |
| Shared timer connectivity issue | Resolved |
| Production message notification processing | Passed |
| Final application testing | Passed |
| Presentation recording | Completed |
| Presentation video link | Provided |
| Presentation slide link | Provided |
| Final APK submission method | iCollege |

## 35. Final Testing Conclusion

FocusNFlow completed its recorded automated and manual
testing process.

The final regression suite contained 985 passing automated
tests, with zero failed automated tests.

The graduate optimization engine generated feasible selected
schedules for all 20 synthetic evaluation scenarios.

The optimization results demonstrated improved workload
distribution while maintaining baseline scheduled workload
and deadline risk.

Security, reliability, authorization, error handling, and
application functionality were evaluated throughout development.

The final preparation process also identified and resolved
a native Android messaging configuration issue and an
emulator network connectivity issue.

The completed application, research evaluation, development
history, documentation, and presentation provide evidence
of the implemented graduate-level project.

Final testing status: PASS

## 36. Developer Confirmation

I confirm that I completed the recorded application testing,
reviewed the implementation, investigated the identified
issues, and verified the final working application.

Developer: Isaac Owusu

Course: CSC 6360 — Mobile App Development

Institution: Georgia State University

Date: December 13, 2026
