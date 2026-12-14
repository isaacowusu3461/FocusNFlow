
# AI Usage Log — FocusNFlow

## Project Information

- Developer: Isaac Owusu
- Course: CSC 6360 — Mobile App Development
- Project: FocusNFlow
- Track: Graduate
- Semester: Fall 2026

## 1. Purpose of AI Usage

I used ChatGPT as a development assistant throughout
the project, primarily for suggesting architectural
decisions, designing tests, and identifying errors.


## 2. Architectural Decisions

AI assistance helped me explore architectural approaches
for organizing the application.

These included:

- Separating models, services, providers, and screens.
- Using Riverpod for state management.
- Organizing Firestore collections and relationships.
- Designing authentication and authorization mechanisms.
- Evaluating alternative scheduling approaches.
- Separating application logic from backend services.

I evaluated these suggestions based on the project
requirements and compatibility with my application.

## 3. Test Design

AI assistance helped me identify appropriate test
scenarios, including:

- Normal application behavior.
- Invalid user inputs.
- Boundary conditions.
- Unauthorized access attempts.
- Network and service failures.
- Scheduling conflicts.
- Regression testing.
- Performance and accessibility verification.

I executed the tests in my development environment
and recorded the observed results in TEST_LOG.md.

## 4. Error Identification

I used AI assistance to investigate errors encountered
during development.

Examples include:

- Flutter dependency compatibility issues.
- Dart compilation and analyzer errors.
- Firebase configuration errors.
- Firestore security rule deployment issues.
- Cloud Storage integration errors.
- Cloud Functions deployment errors.
- Android build configuration issues.

Suggested corrections were evaluated through local
execution and additional testing.

## 5. Accepted and Revised Suggestions

| Area | AI Suggestion | Decision |
|---|---|---|
| Architecture | Layered application structure | Accepted |
| State management | Riverpod | Accepted |
| Scheduling | Deadline-first comparison baseline | Accepted |
| Optimization | Bounded candidate search | Accepted |
| Testing | Normal, boundary, and failure scenarios | Accepted |
| File picking | Package API implementation | Revised for compatibility |
| Notifications | Package dependency selection | Revised for Android compatibility |
| Security rules | Firestore rule organization | Revised following deployment checks |

## 6. AI Tool Selection

ChatGPT was the primary AI development assistant
used for this project.

I selected it because it supported technical
discussions, architectural exploration, test design,
and debugging.

A formal comparison of different generative AI
models was not conducted.

## 7. Verification

AI suggestions were not assumed to be correct.

Verification included:

- Flutter static analysis.
- Flutter automated tests.
- Backend unit tests.
- Firebase Emulator integration tests.
- Manual application testing.
- Security and authorization verification.
- Release APK verification.

The final automated test results were:

| Test Category | Passed |
|---|---:|
| Flutter automated tests | 815 |
| Backend unit tests | 95 |
| Firebase Emulator integration tests | 75 |
| Total | 985 |

## 8. Privacy, Ethics and Licensing

The scheduling algorithms execute locally without
requiring an external generative AI service.

Synthetic data was used for the graduate research
evaluation instead of private student records.

Scheduling recommendations depend on user-provided
information and may not reflect every student's
individual circumstances.

Third-party dependencies remain subject to their
respective licenses.

AI assistance does not remove the responsibility
to verify implementation accuracy, security,
privacy, and appropriate attribution.

## 9. Personal Reflection

AI assistance helped me explore architectural
decisions, identify potential test scenarios,
and investigate development errors.

The development process reinforced the importance
of testing suggestions rather than accepting them
without verification.

I remain responsible for understanding, testing,
explaining, and maintaining the submitted application.

## 10. Declaration

I acknowledge the use of AI assistance during the
development of FocusNFlow.

The reported application behavior and test results
are based on verification performed in my development
environment.

Developer: Isaac Owusu

Date: December 13, 2026
