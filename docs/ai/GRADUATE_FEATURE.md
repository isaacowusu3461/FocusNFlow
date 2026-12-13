
# FocusNFlow Graduate Feature

## 1. Feature Name

Graduate Constraint-Based Study Optimizer

## 2. Feature Description

The graduate study optimizer generates personalized academic
schedules by evaluating multiple candidate scheduling
configurations.

It considers academic workload, assignment deadlines,
prerequisites, difficulty levels, available study time,
accepted group sessions, daily study limits, and recovery
break preferences.

The feature compares three scheduling strategies and selects
the best feasible candidate according to the defined
optimization objectives.

## 3. User Story

As a student managing multiple academic assignments, I want
the application to generate a balanced study schedule that
respects my availability and deadlines so that I can organize
my academic workload more effectively.

## 4. Inputs

The graduate optimizer uses:

- Authenticated student profile.
- Pending and completed assignments.
- Assignment deadlines.
- Estimated assignment durations.
- Assignment difficulty levels.
- Assignment prerequisites.
- Available study days.
- Available daily study periods.
- Accepted study sessions.
- Planning horizon.
- Maximum daily study duration.
- Preferred study block duration.
- Recovery break duration.

Assignment information and availability preferences are
provided by the student.

## 5. Outputs

The optimizer produces:

- Selected feasible study schedule.
- Deadline-first baseline schedule.
- Intelligent priority-based schedule.
- Scheduled study blocks.
- Recovery breaks.
- Unscheduled assignment information.
- Workload completion measurements.
- Assignment scheduling completion measurements.
- Deadline risk scores.
- Daily workload imbalance measurements.
- Difficulty-weighted imbalance measurements.
- Peak daily workload measurements.
- Candidate evaluation statistics.
- Optimization explanations.

## 6. Implementation Architecture

The feature uses the following processing sequence:

    Student Profile and Academic Data
                  |
                  v
        Scheduling Input Builder
                  |
                  v
       Graduate Optimization Engine
                  |
                  v
        Candidate Schedule Generation
                  |
                  v
         Constraint Evaluation
                  |
                  v
        Optimization Metric Evaluation
                  |
                  v
        Best Feasible Candidate Selection
                  |
                  v
         Optimization Result Provider
                  |
                  v
         Graduate Optimizer Interface

The research results use a separate data flow:

    Fixed Synthetic Dataset
                  |
                  v
           Evaluation Runner
                  |
                  v
          Generated Research Results
                  |
                  v
          Bundled Summary Asset
                  |
                  v
          Research Results Interface

## 7. Main Implementation Files

### Models

- lib/models/optimization_metrics.dart
- lib/models/optimization_result.dart

### Services

- lib/services/optimization_evaluator.dart
- lib/services/graduate_optimization_engine.dart
- lib/services/scheduling_input_builder.dart
- lib/services/scheduling_engine.dart
- lib/services/scheduling_evaluator.dart

### Evaluation

- lib/evaluation/evaluation_scenario.dart
- lib/evaluation/evaluation_dataset.dart
- lib/evaluation/evaluation_runner.dart

### State Management

- lib/providers/optimization_provider.dart

### User Interface

- lib/screens/optimization/graduate_optimizer_screen.dart
- lib/screens/optimization/research_results_screen.dart
- lib/widgets/optimization_results_card.dart

### Research Asset

- assets/evaluation/research_summary.json

## 8. Firebase Integration

Firebase Authentication identifies the authenticated student.

Cloud Firestore provides the student's assignment records,
profile preferences, and accepted study sessions through
existing application services.

The graduate optimization engine processes the scheduling
inputs locally.

The feature does not introduce a new external AI API or
transmit personal scheduling inputs to a third-party
language model.

## 9. Algorithm Description

The graduate optimizer performs the following steps:

1. Construct the original scheduling input.
2. Generate the deadline-first baseline.
3. Generate the intelligent priority-based schedule.
4. Generate alternative scheduling configurations.
5. Evaluate each candidate against the original constraints.
6. Reject candidates with detected constraint violations.
7. Calculate optimization metrics for feasible candidates.
8. Compare candidates using the defined objective order.
9. Select the best feasible candidate.
10. Generate explanations and comparison measurements.
11. Display the selected schedule and alternative strategies.

The candidate search is limited to 24 schedules per request.

## 10. Failure Handling

The feature handles the following conditions:

- Invalid scheduling preferences.
- Missing student profile.
- Unauthenticated users.
- Account identity changes.
- Unavailable assignment data.
- Unavailable calendar data.
- Empty academic workloads.
- Insufficient study availability.
- Missing assignment prerequisites.
- Circular assignment dependencies.
- Expired assignment deadlines.
- Infeasible candidate schedules.
- Research asset loading failures.

When an assignment cannot be scheduled, the remaining workload
is reported instead of silently violating scheduling constraints.

When no feasible candidate can be selected, the optimizer
reports an error rather than recommending an invalid schedule.

## 11. Research Evaluation

The graduate optimizer was evaluated using 20 fixed synthetic
academic scenarios.

The experiment compared deadline-first, intelligent, and
graduate-optimized scheduling.

Verified results:

- Improved scenarios: 13.
- Matched scenarios: 7.
- Worse scenarios: 0.
- Feasible optimized scenarios: 20.
- Evaluated candidates: 428.
- Rejected candidates: 78.
- Average optimization execution time: 4.10745 milliseconds.
- Average workload imbalance reduction: approximately 63.09%.
- Difficulty-weighted imbalance reduction: approximately 61.87%.
- Average peak daily workload reduction: approximately 38.31%.

The optimizer maintained the same aggregate scheduled workload,
assignment scheduling completion, and deadline risk as the
deadline-first baseline.

## 12. Acceptance Criteria

| ID | Acceptance Criterion | Status |
|---|---|---|
| G1 | Generate a personal optimized schedule | Passed |
| G2 | Use academic workload and profile availability | Passed |
| G3 | Respect accepted study session conflicts | Passed |
| G4 | Evaluate original scheduling constraints | Passed |
| G5 | Compare three scheduling strategies | Passed |
| G6 | Limit candidate search to 24 schedules | Passed |
| G7 | Report unscheduled workload | Passed |
| G8 | Display workload optimization metrics | Passed |
| G9 | Display candidate evaluation statistics | Passed |
| G10 | Provide optimization explanations | Passed |
| G11 | Evaluate 20 fixed experimental scenarios | Passed |
| G12 | Generate reproducible research evidence | Passed |
| G13 | Display actual research measurements | Passed |
| G14 | Maintain account-specific optimization state | Passed |
| G15 | Preserve existing AI planner functionality | Passed |

The statuses reflect the completed automated and manual
verification reported during development.

## 13. Automated Testing

The graduate feature introduces:

- 40 optimization evaluator tests.
- 40 graduate optimization engine tests.
- 25 evaluation dataset tests.
- 25 evaluation runner tests.
- 30 optimization interface tests.

Total new automated regression tests: 160.

The experiment export test is executed separately when
RUN_GRADUATE_EVALUATION is enabled.

The graduate feature also includes 35 manual application tests
and eight research evidence verification checks.

## 14. Evidence

Experimental evidence:

- docs/ai/evaluation/dataset.json
- docs/ai/evaluation/results.json
- docs/ai/evaluation/results.csv
- docs/ai/evaluation/RESULTS.md
- docs/ai/evaluation/RESEARCH_REPORT.md
- docs/ai/evaluation/THREATS_TO_VALIDITY.md

Planned application screenshot evidence:

- docs/evidence/graduate_optimizer_preferences.png
- docs/evidence/graduate_optimized_schedule.png
- docs/evidence/graduate_strategy_comparison.png
- docs/evidence/graduate_optimization_explanations.png
- docs/evidence/graduate_research_summary.png
- docs/evidence/graduate_research_charts.png

Screenshot files should be included only after actual capture.

## 15. Current Scope and Limitations

The feature implements local heuristic scheduling optimization
rather than a trained machine learning model.

The system uses manually entered academic deadlines and
student-provided availability preferences.

Automatic syllabus parsing, historical learning-pattern
prediction, and personalized resource recommendation ranking
are not implemented by this optimizer.

Personal graduate optimization results are maintained in
memory and are not currently saved as graduate optimization
records in Firestore.

The original AI planner's saved study plan functionality
remains available separately.

The graduate optimizer is a decision-support feature.
Students retain responsibility for reviewing their schedules
and completing their academic assignments.
