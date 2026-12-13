
# Graduate Study Scheduling Optimization Model

## 1. Research Problem

The FocusNFlow graduate scheduling feature investigates how
constraint-based scheduling can organize academic workloads
while respecting student availability, deadlines, assignment
dependencies, and daily study limits.

The research compares a conventional deadline-first strategy
with intelligent and optimization-based scheduling approaches.

## 2. Research Question

Can a constraint-based optimization approach improve academic
workload scheduling, deadline safety, and workload distribution
compared with a conventional deadline-first strategy?

## 3. Hypothesis

The optimization approach may improve scheduling outcomes
in scenarios involving competing deadlines, different assignment
difficulty levels, limited availability, and prerequisite
relationships.

This hypothesis will be evaluated using fixed experimental
scenarios. Improvement is not assumed before evaluation.

## 4. Decision Variables

Each scheduling decision identifies:

- The assignment being scheduled.
- The beginning of the study block.
- The ending of the study block.
- The duration of the study block.
- The placement of recovery breaks.

## 5. Hard Constraints

- Study blocks must remain within the planning horizon.
- Study blocks must respect available study windows.
- Study blocks must avoid occupied time windows.
- Study blocks must not overlap.
- Assignment deadlines must be respected.
- Daily study limits must be respected.
- Assignment prerequisite relationships must be respected.
- Scheduled workload must not exceed assignment requirements.
- Configured block and break constraints must be respected.

## 6. Optimization Objectives

The optimization approach uses lexicographic comparison.

Objectives are evaluated in the following order:

1. Minimize hard constraint violations.
2. Minimize unscheduled study minutes.
3. Minimize the number of incompletely scheduled assignments.
4. Minimize average deadline risk.
5. Minimize difficulty-weighted daily workload imbalance.
6. Minimize daily study workload imbalance.
7. Minimize peak daily study minutes.

Only feasible candidate schedules are eligible for final
selection.

## 7. Workload Completion

Workload completion percentage is calculated as:

Scheduled minutes / Required minutes * 100

Scheduled minutes are capped at the required workload for
each assignment when calculating this metric.

## 8. Daily Workload Balance

Daily workload imbalance is measured using the population
standard deviation of daily study minutes.

Available study days with no scheduled workload are included.

Days without sufficient available time for a minimum study
block are excluded unless the evaluated schedule contains
study blocks on those days.

A lower standard deviation represents a more evenly
distributed study workload.

This metric does not normalize workload by daily availability.
Therefore, days with different available study durations may
not have equally achievable workload targets.

## 9. Difficulty-Weighted Workload

Assignment difficulty weights are:

- Easy: 1
- Medium: 2
- Hard: 3

Difficulty-weighted workload is calculated by multiplying
scheduled study minutes by the assignment difficulty weight.

The standard deviation of daily weighted workload measures
the distribution of estimated academic difficulty.

These weights are design assumptions and are not empirically
validated measurements of cognitive load.

## 10. Deadline Risk

Deadline risk is represented by a value between zero and one.

For fully scheduled assignments, risk is calculated as:

Risk = max(0, min(1, 1 - SlackMinutes / 1440))

SlackMinutes represents the time between the final scheduled
study block and the assignment deadline.

An incompletely scheduled assignment receives a risk value
of one.

The overall schedule risk is the average risk across pending
assignments.

The 24-hour risk window is a configurable design assumption
for this evaluation model, not a measured probability of
missing an academic deadline.

## 11. Baseline

The deadline-first scheduler serves as the conventional
baseline.

All scheduling strategies will be evaluated using identical
input data, planning periods, availability, and hard
constraints.

## 12. Experimental Method

The evaluation will use fixed synthetic academic scenarios.

Each strategy will be evaluated using:

- Constraint violations
- Scheduled workload percentage
- Assignment completion percentage
- Remaining workload
- Deadline risk
- Daily workload imbalance
- Difficulty-weighted workload imbalance
- Peak daily study minutes

Actual numerical results will be recorded after running
the evaluation experiments.

## 13. Ethical Considerations

The system provides academic planning recommendations.

It does not diagnose fatigue, stress, learning disabilities,
or other medical conditions.

Difficulty weights and recovery preferences are simplified
scheduling assumptions.

Students retain control over their academic workload and
may adjust generated schedules.

## 14. Limitations

The optimization approach does not guarantee a globally
optimal solution.

Synthetic experiments do not establish improvements in
academic grades or student well-being.

Deadline risk is a heuristic score rather than a calibrated
probability.

The selected objective ordering reflects project design
priorities and may not represent every student's preferences.

All experimental conclusions must be supported by actual
evaluation results.


## 15. Graduate Optimization Algorithm

The graduate optimization engine extends the original
scheduling engine using a bounded multi-candidate search.

The original deadline-first and intelligent schedules are
retained as reference candidates.

Additional candidates are generated by varying:

- Preferred study block duration.
- Maximum daily study allocation.
- Scheduling strategy.

The candidate daily workload target is estimated by dividing
the required study workload by the number of available
study days.

The estimated target is rounded upward to a 15-minute
interval and restricted to the original daily study limit.

The optimization process does not change assignment
deadlines, prerequisite relationships, occupied time
windows, minimum block duration, or recovery break duration.

## 16. Candidate Selection

The optimization process performs the following steps:

1. Generate the original deadline-first schedule.
2. Generate the original intelligent schedule.
3. Calculate alternative daily workload targets.
4. Calculate alternative preferred study block durations.
5. Generate alternative scheduling candidates.
6. Validate each candidate against the original input.
7. Reject candidates containing hard constraint violations.
8. Evaluate feasible candidates using optimization metrics.
9. Select the best candidate using lexicographic comparison.
10. Return the selected schedule and evaluation results.

The candidate search is limited to 24 configurations,
including the original baseline and intelligent schedules.

Equivalent configurations are not evaluated repeatedly.

When candidates have identical optimization metrics,
the earlier candidate is retained.

## 17. Optimization Guarantees

When the original baseline and intelligent schedules are
feasible, the selected schedule cannot perform worse than
either reference schedule according to the defined
lexicographic comparator.

This guarantee applies to the overall objective ordering,
not to every individual metric.

For example, a schedule may have greater workload imbalance
if it schedules more required academic work.

The algorithm does not guarantee a globally optimal result.

## 18. Computational Limitations

The bounded search evaluates at most 24 candidate schedules.

The optimization engine executes locally using Dart.

Execution time depends on assignment count, planning horizon,
availability windows, prerequisite complexity, and device
performance.

Execution duration is recorded for experimental analysis.

The current implementation performs synchronous computation.
Additional background processing may be needed for unusually
large scheduling inputs.

If every generated candidate is infeasible, the optimization
engine reports an explicit error rather than selecting an
invalid schedule.

## 19. Reproducibility

Candidate configurations are generated in deterministic order.

Identical scheduling inputs should produce identical selected
study blocks and optimization metrics.

Execution time and generated document identifiers are not
expected to be identical between runs.

Fixed experimental scenarios and numerical comparisons will
be introduced during the next implementation phase.

