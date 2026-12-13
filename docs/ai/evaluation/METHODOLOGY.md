
# FocusNFlow Graduate Scheduling Evaluation Methodology

## 1. Research Objective

The objective of this evaluation is to investigate whether
bounded constraint-based scheduling optimization can improve
academic workload allocation compared with conventional
deadline-first scheduling.

## 2. Dataset

Dataset version: 1.0.0

The evaluation uses 20 fixed synthetic academic scheduling
scenarios.

The scenarios represent different workload sizes, assignment
deadlines, difficulty levels, prerequisite relationships,
availability restrictions, scheduling conflicts, recovery
breaks, and incomplete scheduling conditions.

All scenarios use a fixed planning period beginning on
January 11, 2027, and ending on January 18, 2027.

No actual student records are used.

## 3. Compared Strategies

### Deadline-First Baseline

Assignments are prioritized according to submission deadlines.

### Intelligent Scheduling

Assignments are prioritized using the original intelligent
heuristic, which considers deadline urgency, difficulty,
remaining workload, and scheduling flexibility.

### Graduate Optimization

The optimization engine evaluates up to 24 candidate
configurations and selects the best feasible candidate
using lexicographic comparison.

The original deadline-first and intelligent schedules are
included in the candidate set.

## 4. Experimental Controls

All three strategies receive the same:

- Assignment information
- Assignment deadlines
- Prerequisite relationships
- Available study windows
- Occupied study windows
- Planning horizon
- Original daily study limit
- Minimum block duration
- Recovery break duration

The graduate optimizer may vary preferred block durations
and reduce candidate daily workload limits.

Every generated candidate is evaluated against the original
scheduling input.

## 5. Evaluation Metrics

The evaluation records:

- Required study minutes
- Scheduled study minutes
- Unscheduled study minutes
- Workload completion percentage
- Fully scheduled assignments
- Assignment completion percentage
- Deadline risk
- Daily workload imbalance
- Difficulty-weighted workload imbalance
- Peak daily study minutes
- Constraint violations
- Schedule feasibility
- Evaluated candidate count
- Rejected candidate count
- Optimization execution duration

## 6. Aggregation Method

Overall workload completion is calculated using the total
scheduled minutes divided by total required minutes across
all scenarios.

Overall assignment completion is calculated using the total
fully scheduled assignments divided by total pending
assignments across all scenarios.

Deadline risk and workload balance measurements are averaged
across scenarios containing pending assignments.

The empty workload scenario is excluded from these averages
to avoid artificially reducing the reported values.

## 7. Comparison Method

A result is classified as improved, matched, or worse
according to the lexicographic optimization comparator.

Improvement does not necessarily mean that every individual
metric improves.

For example, greater workload completion may be preferred
even when daily workload imbalance increases.

## 8. Reproducibility

The dataset uses fixed assignment identifiers, dates,
durations, availability windows, and scheduling parameters.

The scheduling algorithms use deterministic candidate
ordering and tie-breaking.

Repeated evaluations in the same environment should produce
identical scheduling decisions and optimization metrics.

Execution duration and report generation timestamps may
differ between runs.

The experiment uses local calendar dates. The same time zone
should be used when reproducing the evaluation.

## 9. Experiment Execution

Run the following command from the project root:

RUN_GRADUATE_EVALUATION=1 flutter test \
test/run_graduate_evaluation_test.dart --reporter expanded

## 10. Generated Evidence

The experiment generates:

- dataset.json
- results.json
- results.csv
- RESULTS.md

These files contain the fixed experimental inputs, detailed
strategy results, quantitative measurements, and research
summary.

## 11. Acceptance Criteria

- All 20 scenarios execute successfully.
- Every selected optimized schedule is feasible.
- Selected schedules do not perform worse than the baseline
  according to the defined comparator.
- Every strategy receives identical original input data.
- Repeated experiments produce identical scheduling metrics.
- Numerical results are exported successfully.
- Unscheduled workload is explicitly reported.

## 12. Threats to Validity

The dataset is synthetic and does not represent a random
sample of actual university students.

The optimization method includes the baseline in its
candidate set. Therefore, non-inferiority according to the
comparator is a property of the selection method rather
than independent evidence of generalization.

Difficulty weights and deadline risk parameters are
design assumptions rather than empirically calibrated
measurements.

The workload balance metric does not normalize study
minutes by available daily capacity.

The experiment does not measure academic grades, actual
assignment completion, cognitive load, or student well-being.

Execution time is dependent on the testing environment.

## 13. Ethical Considerations

No personally identifiable student information is required
for the experiments.

The system provides scheduling recommendations and does not
make medical, psychological, or academic performance claims.

## 14. Research Evidence

Actual numerical results must be generated by executing
the experiment.

Results must not be invented or manually adjusted to
support the research hypothesis.
