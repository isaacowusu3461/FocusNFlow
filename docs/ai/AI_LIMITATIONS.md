
# AI Limitations and Ethical Considerations

## 1. Algorithm Limitations

The FocusNFlow Intelligent Study Planner uses a deterministic heuristic algorithm.

It does not guarantee a globally optimal schedule.

The intelligent strategy may perform better, equally well, or worse than the deadline-first baseline depending on the scheduling scenario.

## 2. Estimated Assignment Duration

The scheduling engine depends on estimated assignment durations provided by students.

Incorrect estimates may produce schedules that do not accurately reflect the actual time required to complete assignments.

## 3. Availability Accuracy

The generated schedule depends on the accuracy of student availability preferences and recorded study sessions.

Unrecorded commitments may cause differences between the generated schedule and a student's actual availability.

## 4. Difficulty and Recovery

Assignment difficulty is based on user-selected categories.

Recovery breaks are scheduling preferences and are not medical or psychological recommendations.

The application does not diagnose stress, fatigue, learning disabilities, or other health conditions.

## 5. Student Autonomy

Generated schedules are recommendations rather than mandatory academic decisions.

Students remain responsible for reviewing their schedules and adjusting their assignments and availability when necessary.

## 6. Privacy

Scheduling calculations are performed locally.

The application does not send assignment descriptions or student schedules to an external AI provider.

Saved plans are stored in private Firestore subcollections associated with authenticated accounts.

## 7. Security Limitations

Firestore security rules validate document ownership, required fields, supported strategies, and structural limits.

Detailed scheduling feasibility is evaluated by the Flutter application.

Firestore rules do not independently evaluate every nested scheduling block or reproduce the scheduling algorithm.

A modified client could therefore submit malformed scheduling information to its own private collection.

Saved plans should not be treated as independently certified scheduling results.

## 8. Historical Study Plans

Saved study plans represent historical snapshots.

They do not automatically update when assignments, availability, or study sessions change.

Students should generate a new schedule when their circumstances change.

## 9. Storage Limitations

The current implementation supports:

- A maximum of 500 scheduling blocks per saved plan.
- A maximum of 200 assignments per saved plan.
- A maximum planning period of 30 days.
- A history displaying the latest 50 saved plans.

The application does not currently provide complete history pagination.

## 10. Offline Behavior

The scheduling algorithm can execute locally when the required input information is available.

Firestore synchronization requires connectivity.

Offline writes may remain pending until connectivity is restored.

Queued Firestore writes cannot currently be cancelled through the planner interface.

## 11. Duplicate Study Plans

The application prevents repeated saves of the same generated plan during the current planner screen session.

Global duplicate prevention across devices and application restarts is not implemented.

## 12. Evaluation Limitations

Automated and manual tests verify implemented functionality and scheduling constraints.

Passing these tests does not establish that the algorithm improves academic performance or reduces student stress.

Further controlled evaluation would be required to support those claims.

## 13. Future Improvements

Future improvements may include:

- Additional workload optimization techniques.
- More comprehensive scheduling experiments.
- Workload balancing evaluation.
- Improved dependency validation.
- Server-side schedule verification.
- Complete saved plan pagination.
- Stronger duplicate-save prevention.
- Additional accessibility evaluation.
