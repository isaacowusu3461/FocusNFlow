
# FocusNFlow — Performance and Accessibility Report

## Project Information

- Application: FocusNFlow — Campus Study Organizer
- Developer: Isaac Owusu
- Course: CSC 6360 — Mobile App Development
- Evaluation Date: December 13, 2026
- Development Milestone: Commit 17

## 1. Objective

The objective of this evaluation is to assess application
responsiveness, resource management, accessibility,
and graduate scheduling algorithm performance.

The evaluation combines practical application testing
with the reproducible scheduling experiments completed
during Commit 15.

## 2. Evaluation Environment

Application development and verification used:

- Flutter 3.47.2.
- Dart 3.13.2.
- macOS on Apple Silicon.
- Android ARM64 emulator.
- Flutter DevTools.
- Firebase development services.
- Firebase Emulator Suite.

Application responsiveness was evaluated using practical
navigation and feature execution scenarios.

The graduate optimization runtime was measured in the
MacBook research evaluation environment.

## 3. Application Performance

| ID | Verification Scenario | Result |
|---|---|---|
| P1 | Application launch | Passed |
| P2 | Dashboard navigation | Passed |
| P3 | Study room scrolling | Passed |
| P4 | Study group scrolling | Passed |
| P5 | Real-time message updates | Passed |
| P6 | Study calendar responsiveness | Passed |
| P7 | Individual timer updates | Passed |
| P8 | Shared timer synchronization | Passed |
| P9 | Resource upload progress | Passed |
| P10 | Non-blocking resource downloads | Passed |
| P11 | AI study plan generation | Passed |
| P12 | Graduate optimization | Passed |
| P13 | Research results rendering | Passed |
| P14 | Repeated navigation stability | Passed |
| P15 | Background and foreground recovery | Passed |

All 15 application performance checks passed.

## 4. Resource Management

| ID | Verification Scenario | Result |
|---|---|---|
| R1 | Repeated navigation memory observation | Passed |
| R2 | Group chat navigation stability | Passed |
| R3 | Shared timer navigation stability | Passed |
| R4 | Resource transfer cancellation | Passed |
| R5 | Account isolation after logout | Passed |

All five resource management checks passed.

No obvious sustained memory growth was observed during
the performed navigation checks.

This observation does not constitute a comprehensive
memory leak analysis.

## 5. Accessibility

Accessibility verification included readable text,
meaningful labels, touch targets, larger text settings,
navigation, and screen reader behavior.

| ID | Verification Scenario | Result |
|---|---|---|
| A1 | Authentication text readability | Passed |
| A2 | Understandable form labels | Passed |
| A3 | Clear validation messages | Passed |
| A4 | Primary button touch targets | Passed |
| A5 | Meaningful navigation labels | Passed |
| A6 | Dashboard with larger text | Passed |
| A7 | Study rooms with larger text | Passed |
| A8 | Study groups with larger text | Passed |
| A9 | AI planner with larger text | Passed |
| A10 | Graduate optimizer with larger text | Passed |
| A11 | Status information not exclusively color-based | Passed |
| A12 | Visual text contrast | Passed |
| A13 | Scrollable content accessibility | Passed |
| A14 | TalkBack primary navigation announcements | Passed |
| A15 | Normal accessibility settings restored | Passed |

All 15 accessibility checks passed.

These practical checks do not constitute formal WCAG
certification.

## 6. Graduate Optimization Performance

The graduate optimization algorithm was evaluated
using 20 fixed synthetic scheduling scenarios.

Three approaches were compared:

1. Deadline-first scheduling.
2. Intelligent scheduling.
3. Graduate constrained optimization.

The graduate optimizer evaluates multiple candidate
schedules and selects a feasible candidate using
prioritized optimization objectives.

The default maximum search limit is 24 candidates.

## 7. Comparative Research Results

| Metric | Deadline-first | Intelligent | Graduate |
|---|---:|---:|---:|
| Average workload imbalance | 45.79643 | 46.09537 | 16.90171 |
| Difficulty-weighted imbalance | 101.28116 | 101.38504 | 38.61758 |
| Average peak daily workload | 130.5263 | 130.7895 | 80.5263 |
| Constraint violations | 0 | 0 | 0 |
| Fully scheduled assignments | 38 | 33 | 38 |
| Scheduled study minutes | 5925 | 5925 | 5925 |
| Unscheduled study minutes | 1785 | 1785 | 1785 |

The graduate optimization algorithm achieved:

- 63.09% lower average workload imbalance.
- 61.87% lower difficulty-weighted imbalance.
- 38.31% lower average peak daily workload.

These improvements are measured relative to the
deadline-first baseline.

## 8. Optimization Runtime

| Metric | Result |
|---|---:|
| Evaluation scenarios | 20 |
| Evaluated candidates | 428 |
| Feasible candidates | 350 |
| Rejected candidates | 78 |
| Feasible selected plans | 20 |
| Average optimization runtime | 4.10745 ms |
| Improved scenarios | 13 |
| Matched scenarios | 7 |
| Worse scenarios | 0 |

The graduate optimizer improved the selected optimization
objectives in 65% of the evaluated scenarios and matched
the baseline in the remaining 35%.

The optimizer did not improve assignment completion
or deadline risk relative to the deadline-first baseline.

The baseline is included among the optimization
candidates, which contributes to the observed
non-inferiority under the selection objectives.

## 9. Performance Design Decisions

FocusNFlow uses the following design approaches:

- Riverpod-based application state management.
- Repository and service separation.
- Indexed Firestore queries.
- Real-time listeners for collaborative information.
- Bounded group message retrieval.
- Resource upload and download progress reporting.
- Transfer cancellation.
- Local scheduling and optimization.
- Bounded optimization candidate search.
- Cached Remote Config values.
- Error-tolerant Analytics reporting.
- Error-tolerant custom Crashlytics reporting.

These approaches are intended to balance responsiveness,
maintainability, backend resource usage, and reliability.

## 10. Release APK

The Android release APK was successfully built and
installed during release verification.

The normal release build excludes access to intentional
Crashlytics diagnostic controls.

The final APK size is recorded during final distribution
and release packaging.

## 11. Evaluation Limitations

- Optimization evaluation uses synthetic scenarios.
- Algorithm runtime was measured on a MacBook.
- Comprehensive physical-device benchmarking was not
  performed.
- Network latency distributions were not measured.
- Frame timing percentiles were not formally recorded.
- Long-duration memory profiling was not performed.
- Firebase operating costs were not experimentally measured.
- Accessibility testing does not establish WCAG compliance.
- Improved workload distribution does not establish
  improved student grades or academic outcomes.

## 12. Reproducibility

Research evaluation evidence is available in:

- docs/ai/evaluation/dataset.json
- docs/ai/evaluation/results.json
- docs/ai/evaluation/results.csv
- docs/ai/evaluation/RESULTS.md
- docs/ai/evaluation/METHODOLOGY.md
- docs/ai/evaluation/RESEARCH_REPORT.md
- docs/ai/evaluation/THREATS_TO_VALIDITY.md

The research evaluation can be reproduced using:

    RUN_GRADUATE_EVALUATION=1 flutter test \
      test/run_graduate_evaluation_test.dart

Runtime measurements may vary across environments.

## 13. Verification Summary

| Category | Passed |
|---|---:|
| Application performance | 15 |
| Resource management | 5 |
| Accessibility | 15 |
| Total | 35 |

## 14. Conclusion

FocusNFlow passed the performed responsiveness,
resource management, and accessibility checks.

The graduate optimization algorithm demonstrated
improved workload distribution across the fixed
synthetic evaluation dataset while preserving
feasibility and baseline assignment completion.

The documented limitations provide directions for
future physical-device testing, scalability analysis,
accessibility improvement, and real-world evaluation.

Overall Status: PASSED WITH DOCUMENTED LIMITATIONS
