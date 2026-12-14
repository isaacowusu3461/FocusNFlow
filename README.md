# FocusNFlow — Campus Study Organizer

## Project Information

- Developer: Isaac Owusu
- Institution: Georgia State University
- Course: CSC 6360 — Mobile App Development
- Academic Track: Graduate
- Project Type: Individual Final Project
- Development Start: November 22, 2026
- Final Submission Date: December 13, 2026
- Application Version: 1.0.0
- Primary Platform: Android

## Final Submission

| Deliverable | Link |
|---|---|
| GitHub Repository | [FocusNFlow Repository](https://github.com/isaacowusu3461/FocusNFlow) |
| Presentation Video | [YouTube Final Presentation](https://www.youtube.com/watch?v=s8ZtHRO0YAU) |
| Presentation Slides | [Final Presentation Slides](https://docs.google.com/presentation/d/1Iu9qke_jbFIocUzeRpaM-c3Us2FEub416hCqeB39mVE/edit?slide=id.p20#slide=id.p20) |
| Android APK | [FocusNFlow v1.0.0 Release](https://github.com/isaacowusu3461/FocusNFlow/releases/tag/v1.0.0) |

The final Android APK is distributed through GitHub Releases
and is also provided separately through iCollege.

The presentation covers the application architecture, working
features, Firebase integration, Featured AI Logic, graduate
optimization, research evaluation, testing, security, and
individual contributions.

## 1. Project Overview

FocusNFlow is a mobile application designed to help university
students organize their academic activities, collaborate with
classmates, discover study spaces, and manage their study time
effectively.

Students often use separate applications for communication,
scheduling, assignment management, and productivity.
FocusNFlow combines these activities into a single mobile
application.

The application also includes an intelligent study scheduling
engine and a graduate-level constrained optimization engine
that evaluates alternative study schedules.

The scheduling algorithms operate locally on the device
without requiring an external generative AI service.

## 2. Project Objectives

The main objectives of FocusNFlow are to:

- Provide secure authentication and personalized student profiles.
- Support campus study room discovery.
- Enable course-based study groups.
- Support real-time communication between group members.
- Coordinate collaborative study sessions.
- Provide individual and synchronized shared focus timers.
- Support secure academic resource sharing.
- Deliver relevant academic notifications.
- Generate personalized and feasible study schedules.
- Evaluate alternative scheduling strategies against a baseline.
- Integrate all eight required Firebase services.
- Maintain reproducible testing and transparent documentation.

## 3. Core Application Features

### 3.1 Authentication and User Profiles

- Email and password registration.
- Email and password authentication.
- Google Sign-In.
- Password recovery.
- Persistent authentication state.
- Personalized student profiles.
- Course management.
- Study availability preferences.
- Notification preferences.
- Secure logout and device registration cleanup.

### 3.2 Campus Study Room Discovery

- Real-time Firestore room information.
- Room capacity and occupancy indicators.
- Room availability status.
- Building and room filtering.
- Room amenities.
- Map-based room discovery.
- Stale and unknown occupancy handling.

Campus room occupancy information is simulated because an
official university occupancy data source was not available.

The application clearly identifies the simulated nature of
this data.

### 3.3 Study Groups

- Create course-based study groups.
- Discover and join existing groups.
- View group members.
- Group capacity validation.
- Transaction-based membership management.
- Group owner and member permissions.
- Member removal and group departure.
- Access to collaborative group features.

### 3.4 Real-Time Messaging

- Firestore-based group messaging.
- Real-time message updates.
- Ordered message history.
- Message deletion.
- Offline and pending message handling.
- Membership-based access control.
- Backend-generated message notifications.

### 3.5 Study Session Coordination

- Propose collaborative study sessions.
- Accept or decline invitations.
- Revise and cancel sessions.
- Validate session dates and time ranges.
- Detect scheduling conflicts.
- Display study commitments in the calendar.
- Generate notifications for relevant session changes.

### 3.6 Focus Timers

- Individual focus timer.
- Shared group focus timer.
- Preset and custom durations.
- Start, pause, resume, and reset operations.
- Firestore-based shared timer state.
- Server timestamp-based synchronization.
- Authorized timer control.
- Network failure handling.

Shared timer updates require an active internet connection.

### 3.7 Academic Resource Sharing

- Upload supported academic files.
- Download shared resources.
- Upload and download progress indicators.
- Transfer cancellation.
- Resource metadata management.
- File type validation.
- Maximum file size validation.
- Membership-based resource access.
- Authorized resource deletion.

Supported file types include PDF, PNG, JPG, JPEG, and TXT.

The maximum supported file size is 10 MB.

### 3.8 Notifications

- Firebase Cloud Messaging integration.
- Backend-generated notification documents.
- In-app notification center.
- Notification preferences.
- Unread notification indicators.
- Account-aware device registration.
- Authenticated notification navigation.
- Campus announcement topic subscription.
- Secure device cleanup during logout.

### 3.9 Intelligent Study Planner

- Assignment creation and management.
- Assignment deadlines.
- Estimated completion durations.
- Assignment difficulty.
- Prerequisite relationships.
- Personalized study availability.
- Existing study commitments.
- Daily workload limits.
- Configurable study blocks and recovery breaks.
- Deadline-first baseline scheduling.
- Intelligent scheduling strategy.
- Feasibility evaluation.
- Unscheduled workload explanations.
- Saved study plans.

### 3.10 Graduate Study Optimizer

- Constrained schedule optimization.
- Multiple candidate schedule generation.
- Configurable candidate search limit.
- Hard constraint validation.
- Deadline-first baseline comparison.
- Intelligent strategy comparison.
- Optimized schedule selection.
- Workload balance evaluation.
- Difficulty-weighted workload evaluation.
- Deadline risk evaluation.
- Interactive research results.

## 4. Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform application development |
| Dart | Application programming language |
| Riverpod | Reactive state management |
| Firebase Authentication | User identity management |
| Cloud Firestore | Real-time application data |
| Firebase Storage | Academic file storage |
| Firebase Cloud Messaging | Push notifications |
| Cloud Functions | Automated backend processing |
| Firebase Remote Config | Remote feature configuration |
| Firebase Analytics | Application engagement tracking |
| Firebase Crashlytics | Application error monitoring |
| Node.js | Cloud Functions runtime |
| JavaScript | Backend implementation |
| Git | Version control |
| GitHub | Repository and development history |
| Android Studio | Android development and emulator |
| Visual Studio Code | Application development |

## 5. System Architecture

FocusNFlow uses a layered architecture that separates the
user interface, state management, application services,
data models, scheduling algorithms, and cloud infrastructure.

```text
Flutter User Interface
          |
Riverpod Providers and Controllers
          |
Application Services and Data Models
          |
          +---------------------------+
          |                           |
Firebase Cloud Services       Local Scheduling Engine
          |                           |
Authentication                Deadline-First Baseline
Firestore                     Intelligent Scheduling
Storage                       Graduate Optimization
Cloud Messaging               Constraint Evaluation
Cloud Functions               Research Evaluation
Remote Config
Analytics
Crashlytics
```

This architecture improves maintainability, separation of
responsibilities, and testability.

The scheduling engine is separated from the user interface
and Firebase infrastructure so that its behavior can be
evaluated independently using controlled inputs.

## 6. Firebase Services

All eight required Firebase services are integrated into
FocusNFlow.

| Service | Implementation |
|---|---|
| Authentication | Email/password, Google Sign-In, password recovery, user identity |
| Cloud Firestore | Profiles, rooms, groups, messages, sessions, timers, assignments, plans |
| Cloud Storage | Secure academic resource uploads and downloads |
| Cloud Messaging | Push notifications, topics, device registration, notification navigation |
| Cloud Functions | Automated message and session notification processing |
| Remote Config | Remote feature toggles and optimization configuration |
| Analytics | Custom application events and engagement funnel |
| Crashlytics | Fatal and non-fatal application error reporting |

Firebase Project ID:

```text
focusnflow-ccb7a
```

### 6.1 Cloud Functions

The deployed backend includes functions such as:

- onStudySessionCreated
- onStudySessionUpdated
- onGroupMessageCreated
- onNotificationCreated

Cloud Functions perform automated backend processing and
notification generation.

Production verification demonstrated successful group message
trigger executions that created notification documents.

### 6.2 Remote Config

The following configuration parameters are implemented:

| Parameter | Default |
|---|---|
| ai_planner_enabled | true |
| graduate_optimizer_enabled | true |
| resource_sharing_enabled | true |
| campus_banner_enabled | false |
| campus_banner_message | Welcome to FocusNFlow |
| max_optimization_candidates | 24 |

Remote Config allows selected application behavior to be
managed without distributing a new application build.

Local default values are available when remote configuration
cannot be retrieved.

### 6.3 Firebase Analytics

Fourteen custom Analytics events are implemented:

- dashboard_viewed
- study_rooms_viewed
- study_groups_viewed
- study_group_joined
- study_session_created
- focus_timer_started
- resource_uploaded
- ai_planner_viewed
- study_plan_generated
- study_plan_saved
- graduate_optimizer_viewed
- optimized_plan_generated
- research_results_viewed
- notification_center_viewed

The configured AI Study Planning engagement funnel follows:

```text
Dashboard Viewed
       |
AI Planner Viewed
       |
Study Plan Generated
       |
Study Plan Saved
```

Analytics parameters are restricted to approved operational
information.

Private assignment descriptions, message contents, and
resource contents are not intentionally included in custom
Analytics events.

### 6.4 Firebase Crashlytics

Crashlytics supports fatal and non-fatal error reporting.

A controlled diagnostic build was used during development
to verify crash reporting behavior.

The controlled crash functionality is disabled in the normal
application build.

## 7. Firestore Data Model

The main application data structure includes:

```text
users/
    {userId}/
        assignments/
        study_plans/
        notifications/
        device_tokens/

study_rooms/
    {roomId}

study_groups/
    {groupId}/
        messages/
        sessions/
        focus_timers/
        resources/
```

Personal academic information is associated with individual
users.

Collaborative information is associated with study groups
and protected using authentication and membership-based
security rules.

Binary academic resources are stored in Firebase Storage,
while resource metadata is maintained in Firestore.

## 8. Featured AI Logic

The Featured AI Logic is an intelligent study scheduling
engine.

### Inputs

- Assignment deadlines.
- Estimated assignment durations.
- Assignment difficulty.
- Assignment prerequisites.
- Available study windows.
- Existing study commitments.
- Maximum daily study duration.
- Preferred study block duration.
- Recovery break duration.

### Scheduling Strategies

The application implements two initial scheduling strategies:

1. Deadline-first baseline.
2. Intelligent scheduling.

The deadline-first baseline prioritizes assignments according
to their deadlines.

The intelligent strategy considers additional factors,
including urgency, difficulty, remaining workload, and
scheduling flexibility.

### Outputs

- Scheduled study blocks.
- Assignment completion estimates.
- Scheduled and unscheduled workload.
- Feasibility measurements.
- Scheduling explanations.
- Constraint violation information.

The scheduling engine reports uncovered work instead of
silently ignoring important scheduling constraints.

## 9. Graduate-Level Optimization

The graduate extension implements bounded candidate-based
constrained schedule optimization.

The optimization engine evaluates up to 24 candidate
schedules, depending on the configured search limit.

### Hard Constraints

- Study availability.
- Assignment deadlines.
- Daily study limits.
- Existing academic commitments.
- Prerequisite relationships.
- Overlapping study blocks.
- Configured recovery breaks.

### Optimization Objectives

The engine compares candidate schedules using:

- Constraint violations.
- Unscheduled workload.
- Unscheduled assignment count.
- Deadline risk.
- Difficulty-weighted workload imbalance.
- Workload imbalance.
- Peak daily workload.

The deadline-first baseline is included among the candidate
schedules to provide a fallback.

The selected schedule is based on the implemented
optimization objectives rather than a claim of global
mathematical optimality.

Assignment difficulty and recovery preferences are
non-medical planning estimates.

## 10. Graduate Research Evaluation

The graduate optimizer was evaluated using a fixed synthetic
dataset containing 20 scenarios and 49 assignments.

### Evaluation Summary

| Metric | Result |
|---|---:|
| Evaluation scenarios | 20 |
| Assignments | 49 |
| Candidates evaluated | 428 |
| Feasible candidates | 350 |
| Rejected candidates | 78 |
| Feasible selected schedules | 20/20 |
| Improved scenarios | 13/20 |
| Matched baseline scenarios | 7/20 |
| Worse scenarios | 0/20 |
| Selected constraint violations | 0 |
| Average optimization runtime | 4.11 ms |

### Baseline Comparison

| Metric | Deadline-First | Optimized | Improvement |
|---|---:|---:|
| Workload imbalance | 45.80 | 16.90 | 63.09% |
| Difficulty-weighted imbalance | 101.28 | 38.62 | 61.87% |
| Peak daily workload | 130.53 | 80.53 | 38.31% |
| Deadline risk | 0.2755 | 0.2755 | Maintained |
| Scheduled workload | 5,925 min | 5,925 min | Maintained |
| Unscheduled workload | 1,785 min | 1,785 min | Maintained |
| Constraint violations | 0 | 0 | Maintained |

The results demonstrate improved workload distribution
while maintaining baseline scheduled workload, deadline
risk, and feasibility.

The evaluation does not establish improved student grades,
medical benefits, or performance on real student populations.

The reported runtime was measured on the development
computer, not through a controlled physical Android device
benchmark.

## 11. Security and Privacy

Security was considered throughout application development.

Implemented protections include:

- Firebase Authentication.
- User-specific document ownership.
- Group membership authorization.
- Group owner and member permissions.
- Firestore security rules.
- Firebase Storage security rules.
- Transaction-based membership management.
- Resource type and size validation.
- Backend notification recipient validation.
- Account-aware device registration.
- Authenticated notification navigation.
- Secure logout and notification cleanup.
- Restricted Analytics parameters.
- Local scheduling computation.
- Default-deny access rules.

Personal academic information is not sent to an external
AI inference service.

The application does not rely exclusively on client-side
checks to protect private cloud data.

## 12. Development Environment

The primary development and testing environment was:

| Component | Environment |
|---|---|
| Development computer | MacBook Pro, Apple Silicon |
| Flutter | 3.47.2 |
| Dart | 3.13.2 |
| Android emulator | ARM64 |
| Android test environment | Android API 37 emulator |
| Node.js | 24 |
| Firebase CLI | 15.35.0 |
| FlutterFire CLI | 1.5.0 |
| Primary IDE | Visual Studio Code |
| Android tools | Android Studio |

Android application package:

```text
com.example.focusnflow
```

## 13. Installation and Setup

### Prerequisites

- Flutter SDK.
- Dart SDK.
- Android Studio and Android SDK.
- Android emulator or compatible Android device.
- Node.js.
- Firebase CLI.
- Access to an appropriately configured Firebase project.

### Clone the Repository

```bash
git clone https://github.com/isaacowusu3461/FocusNFlow.git
cd FocusNFlow
```

### Install Flutter Dependencies

```bash
flutter pub get
```

### Verify Development Environment

```bash
flutter doctor
flutter devices
```

### Firebase Configuration

The application requires Firebase configuration for the
target Android application.

For an independent Firebase deployment, configure a
Firebase project using FlutterFire:

```bash
flutterfire configure
```

Enable the required Firebase services and configure
authentication providers, Firestore, Storage, Cloud
Functions, Remote Config, Analytics, and Crashlytics.

Production deployment requires appropriate Firebase
permissions and billing configuration where applicable.

### Run the Application

```bash
flutter run
```

### Install Backend Dependencies

```bash
cd functions
npm install
cd ..
```

### Firebase Deployment

Authorized project maintainers can deploy Firebase
resources using:

```bash
firebase deploy --only firestore:rules,firestore:indexes,storage,functions
```

Deployment must target the intended Firebase project.

Do not deploy to the production project without authorization.

## 14. Android APK

### Final Release

The final tested Android APK is distributed through
GitHub Releases.

Release version: v1.0.0

APK filename: FocusNFlow-v1.0.0.apk

- [GitHub Release Page](https://github.com/isaacowusu3461/FocusNFlow/releases/tag/v1.0.0)
- [Direct APK Download](https://github.com/isaacowusu3461/FocusNFlow/releases/download/v1.0.0/FocusNFlow-v1.0.0.apk)

The APK is also provided separately through iCollege.

### Install the Released APK

1. Open the GitHub Release page.
2. Download FocusNFlow-v1.0.0.apk from the Assets section.
3. Transfer the APK to a compatible Android device if needed.
4. Allow installation from the selected source if prompted.
5. Install the application.
6. Open FocusNFlow.
7. Register an account or sign in using an existing account.

An internet connection is required for Firebase-backed
features.

No private demonstration account credentials are published
in this repository.

### Install Using ADB

With an Android device or emulator connected, run:

```bash
adb devices
adb install -r FocusNFlow-v1.0.0.apk
```

To launch the installed application:

```bash
adb shell monkey -p com.example.focusnflow 1
```

### Build the APK from Source

To generate a release APK from the repository:

```bash
flutter clean
flutter pub get
flutter build apk --release
```

The generated APK is located at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

To install the locally generated APK:

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

### Tested Environment

- Flutter 3.47.2
- Dart 3.13.2
- Android ARM64 emulator
- Android API 37 testing environment

The release APK is intended for coursework demonstration
and evaluation rather than Google Play Store distribution.

The normal release build excludes controlled Crashlytics
diagnostic crash functionality.

## 15. Testing and Quality Assurance

FocusNFlow was developed incrementally with automated
testing, manual verification, backend testing, security
testing, and regression testing.

### Final Automated Test Results

| Test Category | Passed | Failed |
|---|---:|---:|
| Flutter automated tests | 815 | 0 |
| Backend unit tests | 95 | 0 |
| Firebase emulator integration tests | 75 | 0 |
| Total automated tests | 985 | 0 |

All executed automated tests passed.

One optional research evaluation export test was intentionally
excluded from the standard regression run.

Repeated regression executions are not counted as additional
unique tests.

### Intermediate Testing Checkpoints

| Development Checkpoint | Flutter | Backend | Emulator | Total |
|---|---:|---:|---:|---:|
| Cloud Functions | 210 | 50 | 30 | 290 |
| Graduate Optimization | 665 | 95 | 75 | 835 |
| Firebase Monitoring Integration | 815 | 95 | 75 | 985 |
| Final Regression | 815 | 95 | 75 | 985 |

These checkpoints represent cumulative testing progress.

### Additional Verification

- Authentication and account recovery.
- Profile persistence.
- Group membership management.
- Real-time messaging.
- Study session validation.
- Shared timer synchronization.
- Resource upload and download.
- Notification processing.
- Scheduling feasibility.
- Graduate optimization.
- Remote configuration.
- Analytics event handling.
- Crashlytics diagnostics.
- Security authorization.
- Performance and accessibility.
- Android release build verification.

### Security and Quality Verification

| Verification Category | Passed |
|---|---:|
| Security audit checks | 12 |
| Firebase authorization scenarios | 30 |
| Performance checks | 15 |
| Resource management checks | 5 |
| Accessibility checks | 15 |
| Requirements review checks | 12 |
| Total | 89 |

### Run Flutter Tests

```bash
flutter analyze
flutter test
```

### Run Backend Unit Tests

```bash
cd functions
npm test
cd ..
```

### Run Firebase Emulator Integration Tests

```bash
firebase emulators:exec \
  --only auth,firestore,functions,storage \
  --project demo-focusnflow \
  "npm --prefix functions run test:integration"
```

### Reproduce the Graduate Evaluation

```bash
RUN_GRADUATE_EVALUATION=1 \
flutter test test/run_graduate_evaluation_test.dart
```

Detailed testing records are available in:

[TEST_LOG.md](TEST_LOG.md)

## 16. Milestones and Scope Delivery

FocusNFlow was developed through 18 planned development
milestones.

| Milestone | Date | Deliverable |
|---:|---|---|
| 1 | Nov 22, 2026 | Initial project setup |
| 2 | Dec 4, 2026 | Firebase configuration |
| 3 | Dec 4, 2026 | Email authentication |
| 4 | Dec 7, 2026 | Google Sign-In |
| 5 | Dec 8, 2026 | Dashboard and profiles |
| 6 | Dec 10, 2026 | Study room discovery |
| 7 | Dec 10, 2026 | Course-based study groups |
| 8 | Dec 10, 2026 | Real-time messaging |
| 9 | Dec 10, 2026 | Study session coordination |
| 10 | Dec 11, 2026 | Focus timers |
| 11 | Dec 11, 2026 | Firebase Storage |
| 12 | Dec 11, 2026 | Cloud Functions |
| 13 | Dec 12, 2026 | Cloud Messaging |
| 14 | Dec 13, 2026 | Intelligent study planner |
| 15 | Dec 13, 2026 | Graduate optimization |
| 16 | Dec 13, 2026 | Remote Config, Analytics, Crashlytics |
| 17 | Dec 13, 2026 | Security and final regression |
| 18 | Final submission | Documentation, presentation and APK release |

The first 17 development milestones were committed before
the final submission deadline.

The dated repository history provides attributable evidence
of incremental development and intermediate checkpoints.

Some implementation milestones were committed later than
their original proposed checkpoint dates.

The milestone report explains the development timeline,
delivered scope, testing checkpoints, and implementation
limitations.

### Milestone Evidence

- [Milestones and Scope Delivery Report](docs/MILESTONES_AND_SCOPE_DELIVERY.docx)
- [Dated Commit History](docs/evidence/commit_history.txt)
- [GitHub Commit History](https://github.com/isaacowusu3461/FocusNFlow/commits)
- [Early and Intermediate Milestones](docs/evidence/github_early_milestones.png)
- [Advanced and Final Milestones](docs/evidence/github_final_milestones.png)

## 17. Implementation Evidence

The evidence directory contains screenshots documenting
Firebase configuration, application data, backend
processing, Analytics, and development history.

| Evidence | File |
|---|---|
| Authentication providers | [Screenshot](docs/evidence/auth_providers.webp) |
| Authentication users | [Screenshot](docs/evidence/auth_users.webp) |
| Firestore collections | [Screenshot](docs/evidence/firestore_collections.webp) |
| Resource metadata | [Screenshot](docs/evidence/storage_resources.webp) |
| Deployed Cloud Functions | [Screenshot](docs/evidence/functions_deployed.webp) |
| Cloud Functions execution | [Screenshot](docs/evidence/functions_execution.webp) |
| Remote Config parameters | [Screenshot](docs/evidence/remote_config_console.webp) |
| Analytics DebugView | [Screenshot](docs/evidence/analytics_debugview.webp) |
| Early development milestones | [Screenshot](docs/evidence/github_early_milestones.png) |
| Final development milestones | [Screenshot](docs/evidence/github_final_milestones.png) |

Evidence directory:

[docs/evidence](docs/evidence/)

The resource metadata screenshot documents Firestore resource
records rather than independently establishing binary file
availability in the Storage bucket.

The screenshots provide selected implementation evidence
and complement the testing records and presentation.

## 18. Project Documentation

### General Documentation

- [Testing Log](TEST_LOG.md)
- [AI Usage Log](AI_Usage_Log.md)
- [Security Audit](docs/SECURITY_AUDIT.md)
- [Performance Report](docs/PERFORMANCE_REPORT.md)
- [Requirements Audit](docs/REQUIREMENTS_AUDIT.md)
- [Milestones and Scope Delivery](docs/MILESTONES_AND_SCOPE_DELIVERY.docx)
- [Firebase Services](docs/firebase/FIREBASE_SERVICES.md)
- [Implementation Evidence](docs/evidence/README.md)

### AI Documentation

- [AI Feature](docs/ai/AI_FEATURE.md)
- [AI Contract](docs/ai/AI_CONTRACT.md)
- [AI Limitations](docs/ai/AI_LIMITATIONS.md)
- [Graduate Feature](docs/ai/GRADUATE_FEATURE.md)
- [Optimization Model](docs/ai/OPTIMIZATION_MODEL.md)
- [Research References](docs/ai/RESEARCH_REFERENCES.md)

### Research Evaluation

- [Evaluation Dataset](docs/ai/evaluation/dataset.json)
- [Evaluation Results JSON](docs/ai/evaluation/results.json)
- [Evaluation Results CSV](docs/ai/evaluation/results.csv)
- [Evaluation Results Summary](docs/ai/evaluation/RESULTS.md)
- [Research Methodology](docs/ai/evaluation/METHODOLOGY.md)
- [Research Report](docs/ai/evaluation/RESEARCH_REPORT.md)
- [Threats to Validity](docs/ai/evaluation/THREATS_TO_VALIDITY.md)

## 19. Responsible AI Usage

AI assistance was used during development for architecture
planning, test design, error identification, and
implementation support.

The developer remained responsible for reviewing the code,
understanding the implementation, configuring Firebase,
executing tests, and verifying application behavior.

The application does not depend on an external generative
AI service for its scheduling decisions.

The scheduling algorithms are deterministic, explainable,
and evaluated using reproducible synthetic scenarios.

Additional information is available in:

[AI_Usage_Log.md](AI_Usage_Log.md)

## 20. Presentation Questions

The final presentation addresses the following graduate-level
questions:

| Question ID | Topic | Presenter |
|---|---|---|
| FOC-G1 | Personalized scheduling and baseline evaluation | Isaac Owusu |
| FOC-G2 | Conflicting constraints, difficulty, and recovery | Isaac Owusu |
| GR-07 | Testing and engineering rigor | Isaac Owusu |

The presentation discusses the implementation, working
application, research results, security considerations,
testing evidence, individual contributions, and limitations.

### Presentation Video

[Watch the Final Presentation on YouTube](https://www.youtube.com/watch?v=s8ZtHRO0YAU)

### Presentation Slides

[View the Final Presentation Slides](https://docs.google.com/presentation/d/1Iu9qke_jbFIocUzeRpaM-c3Us2FEub416hCqeB39mVE/edit?slide=id.p20#slide=id.p20)

## 21. Known Limitations

- Campus room occupancy information is simulated.
- Courses and assignments are entered by users.
- Automatic syllabus extraction is not implemented.
- Historical student behavior prediction is not implemented.
- Personalized academic resource ranking is not implemented.
- The research evaluation uses synthetic scenarios.
- Scheduling difficulty and recovery are non-medical estimates.
- The optimizer uses bounded candidate search.
- Cross-group scheduling conflict checks are not globally atomic.
- Push notification delivery is not guaranteed to occur exactly once.
- Shared timer updates require internet connectivity.
- A global administrator role is not implemented.
- Firebase App Check is not enforced.
- Physical-device performance benchmarking was not conducted.
- Large-scale production load testing was not conducted.
- The selected screenshots do not independently establish every
  Firebase runtime behavior.
- Processed Analytics funnel results and crash symbolication
  are not independently established by the selected evidence.

These limitations are documented to distinguish verified
implementation results from future development opportunities.

## 22. Future Improvements

Potential future improvements include:

- Integration with official campus occupancy information.
- Automatic syllabus and assignment extraction.
- University course system integration.
- Evaluation using consented real student schedules.
- More advanced scheduling optimization strategies.
- Improved resource recommendations.
- Additional accessibility evaluation.
- Physical Android device benchmarking.
- Production scalability and reliability testing.
- Additional application security hardening.

## 23. Individual Contributions

FocusNFlow is an individual graduate project.

Isaac Owusu was responsible for:

- Project planning and proposal.
- Application architecture.
- Flutter implementation.
- Firebase configuration.
- Database design.
- Security rules.
- Backend development.
- Intelligent scheduling.
- Graduate optimization.
- Research evaluation.
- Automated and manual testing.
- Documentation.
- Presentation and final demonstration.

Individual contributions are documented through the GitHub
repository history and project evidence.

## 24. Final Project Status

The core application features and graduate optimization
extension have been implemented.

All executed automated tests passed, with 985 passing
automated tests recorded in the final regression suite.

The graduate optimization engine produced feasible selected
schedules for all 20 synthetic evaluation scenarios.

The final submission includes application source code,
testing records, architecture documentation, security
documentation, research evaluation, milestone evidence,
presentation slides, presentation video, and the Android APK.

### Final Deliverables

- [GitHub Repository](https://github.com/isaacowusu3461/FocusNFlow)
- [Final Presentation Video](https://www.youtube.com/watch?v=s8ZtHRO0YAU)
- [Final Presentation Slides](https://docs.google.com/presentation/d/1Iu9qke_jbFIocUzeRpaM-c3Us2FEub416hCqeB39mVE/edit?slide=id.p20#slide=id.p20)
- [Final Android APK Release](https://github.com/isaacowusu3461/FocusNFlow/releases/tag/v1.0.0)
- [Final Testing Log](TEST_LOG.md)

FocusNFlow demonstrates the integration of mobile application
development, cloud infrastructure, secure collaboration,
intelligent scheduling, and constrained optimization.

## Author

Isaac Owusu

Graduate Student — Computer Science

Georgia State University

CSC 6360 — Mobile App Development

Fall 2026
