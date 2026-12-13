
# FocusNFlow — Final Requirements Audit

## Project Information

- Developer: Isaac Owusu
- Course: CSC 6360 — Mobile App Development
- Track: Graduate
- Application: FocusNFlow — Campus Study Organizer
- Audit Date: December 13, 2026

## 1. Objective

This audit reviews the implemented application,
Firebase integrations, Featured AI Logic, graduate
optimization feature, research evaluation, testing,
and final submission requirements.

## 2. Core Application Features

| Feature | Implementation Status |
|---|---|
| Email and password authentication | Implemented |
| Google Sign-In | Implemented |
| Password reset | Implemented |
| User profiles and preferences | Implemented |
| Study room discovery | Implemented |
| Room availability indicators | Implemented using simulated data |
| Course-based study groups | Implemented |
| Group membership management | Implemented |
| Real-time group messaging | Implemented |
| Collaborative study sessions | Implemented |
| Study calendar | Implemented |
| Individual focus timer | Implemented |
| Shared focus timer | Implemented |
| Study resource sharing | Implemented |
| Push notifications and deep links | Implemented |
| Academic assignment management | Implemented |
| AI Study Planner | Implemented |
| Saved study plans | Implemented |
| Graduate Study Optimizer | Implemented |
| Research Results dashboard | Implemented |

## 3. Firebase Integration

| Service | Status |
|---|---|
| Firebase Authentication | Implemented |
| Cloud Firestore | Implemented |
| Cloud Storage | Implemented |
| Firebase Cloud Messaging | Implemented |
| Cloud Functions | Implemented |
| Firebase Remote Config | Implemented |
| Firebase Analytics | Implemented |
| Firebase Crashlytics | Implemented |
| Firebase App Check | Optional, not implemented |

All eight mandatory Firebase services have been
integrated into the application.

Individual service requirements and limitations are
documented in docs/firebase/FIREBASE_SERVICES.md.

## 4. Featured AI Logic

The AI Study Planner provides explainable study
scheduling based on:

- Assignment deadlines.
- Estimated task durations.
- Task difficulty.
- Prerequisite relationships.
- Available study windows.
- Existing study sessions.
- Daily workload limits.
- Preferred study block lengths.
- Break requirements.

The planner identifies unscheduled work when available
time or constraints prevent complete scheduling.

A deadline-first algorithm provides the comparison
baseline.

## 5. Graduate Feature and Challenge

The Graduate Study Optimizer evaluates candidate
schedules using prioritized optimization objectives.

The objectives include:

- Constraint feasibility.
- Unscheduled study minutes.
- Unscheduled assignment count.
- Deadline risk.
- Difficulty-weighted workload imbalance.
- Daily workload imbalance.
- Peak daily workload.

The selected schedule is accompanied by explanations
and comparative metrics.

The optimization implementation uses bounded heuristic
search rather than claiming globally optimal solutions.

## 6. Research Evaluation

The graduate optimization feature was evaluated using
20 fixed synthetic scheduling scenarios.

Results include:

- 20 feasible selected schedules.
- Zero constraint violations.
- 13 improved scenarios.
- Seven matched scenarios.
- Zero worse scenarios.
- 63.09% lower average workload imbalance.
- 61.87% lower difficulty-weighted imbalance.
- 38.31% lower peak daily workload.

Assignment completion and deadline risk did not improve
relative to the deadline-first baseline.

The evaluation demonstrates comparative scheduling
performance under the selected synthetic conditions,
not real-world academic improvement.

## 7. Graduate Rubric Review

| Criterion | Points | Evidence |
|---|---:|---|
| Research and Problem Framing | 10 | Research question, methodology and prior-art documentation review |
| Advanced Conceptual Understanding | 10 | Architecture, algorithm and security explanations |
| Architecture, Firebase and Scalability | 15 | Layered implementation and Firebase integration |
| Featured AI and Master's AI Feature | 20 | AI planner, graduate optimizer and evaluation |
| Creativity and Master's Challenge | 15 | Constraint-based scheduling and comparative results |
| Application, Testing and Reliability | 15 | Automated, manual and emulator verification |
| AI Ethics, Transparency and Ownership | 5 | AI usage log and privacy analysis |
| Engagement and Collaboration | 5 | Attributable GitHub development history |
| Presentation, Communication and Reflection | 5 | Final presentation and demonstration |
| Total | 100 | |

This table maps evidence to the grading criteria.
It does not represent an awarded or predicted grade.

## 8. Known Scope Limitations

The following limitations remain:

- Campus occupancy uses simulated demonstration data.
- Course information is entered by users.
- Automatic syllabus extraction is not implemented.
- Historical learning-pattern prediction is not implemented.
- Personalized resource recommendation ranking is not
  implemented.
- A separate global administrator role is not implemented.
- Processed Analytics funnel results require verification.
- Cross-group scheduling conflict checks are not fully atomic.
- Exactly-once push delivery is not guaranteed.
- Research evaluation uses synthetic rather than real
  student data.
- Comprehensive physical-device benchmarking has not
  been performed.

These limitations are disclosed rather than presented
as completed functionality.

## 9. Supporting Documentation

Project documentation includes:

- README.md
- TEST_LOG.md
- docs/SECURITY_AUDIT.md
- docs/PERFORMANCE_REPORT.md
- docs/REQUIREMENTS_AUDIT.md
- docs/firebase/FIREBASE_SERVICES.md
- docs/ai/AI_FEATURE.md
- docs/ai/AI_CONTRACT.md
- docs/ai/AI_LIMITATIONS.md
- docs/ai/OPTIMIZATION_MODEL.md
- docs/ai/GRADUATE_FEATURE.md
- docs/ai/evaluation/
- docs/evidence/

The final submission must also include a complete
AI_Usage_Log.md and reproducible setup instructions.

Prior-art references, CI coverage, and issue-to-commit
traceability require final completeness verification.

## 10. Final Submission Deliverables

| Deliverable | Status at Commit 17 |
|---|---|
| Working Flutter application | Completed |
| Firebase integration | Implemented |
| Featured AI Logic | Implemented |
| Graduate optimization feature | Implemented |
| Research evaluation | Completed |
| Automated testing | Completed |
| Security audit | Completed |
| Performance and accessibility review | Completed |
| Final README | Final review pending |
| AI usage transparency log | Final review pending |
| Tested APK | Built; distribution pending |
| Presentation slide deck | Pending |
| Demonstration video | Pending |
| Accessible submission links | Pending |

## 11. Presentation Requirements

The final presentation must demonstrate:

- The application and its primary user workflows.
- All eight required Firebase services.
- Featured AI Logic.
- Graduate optimization and research evaluation.
- Security and reliability mechanisms.
- AI-assisted development transparency.
- Known limitations and future improvements.

The presentation must answer the two required
topic-specific graduate questions and at least one
personally owned lifecycle question.

The final demonstration video must be 20–25 minutes
and accessible to the grading team.

## 12. Audit Conclusion

The core application, Firebase integrations, Featured
AI Logic, and graduate optimization feature have been
implemented and extensively tested.

The remaining milestone focuses on completing the
submission documentation, packaging the APK, preparing
the presentation, and recording the demonstration video.

Audit Status: COMPLETED WITH DOCUMENTED LIMITATIONS
