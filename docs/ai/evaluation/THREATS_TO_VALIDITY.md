
# Threats to Research Validity

## 1. Purpose

This document identifies limitations that may affect the
interpretation, reliability, and generalizability of the
FocusNFlow graduate scheduling experiments.

## 2. Internal Validity

All three scheduling strategies are evaluated using the same
original scenario inputs and scheduling constraints.

This reduces differences caused by inconsistent experimental
conditions.

However, the graduate optimizer and constraint evaluator are
implemented within the same project.

An implementation error could affect the evaluation results.

Automated unit tests, fixed edge-case scenarios, and independent
candidate evaluation reduce this risk but do not eliminate it.

## 3. External Validity

The evaluation uses 20 synthetic academic scheduling scenarios.

The scenarios represent different academic scheduling conditions,
but they may not represent the complete range of real student
behavior.

Real students may underestimate assignment duration, change their
availability, interrupt study sessions, or ignore recommendations.

The experimental findings should not be generalized to all
students without additional evaluation.

## 4. Construct Validity

The research uses workload imbalance, difficulty-weighted
imbalance, deadline risk, and assignment scheduling completion
as measures of schedule quality.

These measurements describe properties of generated schedules.

They do not directly measure:

- Academic grades.
- Learning effectiveness.
- Student satisfaction.
- Actual assignment completion.
- Mental health.
- Cognitive fatigue.
- Academic stress.

Difficulty weights are simplified numerical assumptions.

The deadline risk score is a heuristic scheduling measurement,
not an empirically calibrated probability.

## 5. Conclusion Validity

The experiment reports descriptive comparisons across a fixed
dataset.

No statistical significance tests or confidence intervals were
used to establish population-level effects.

The observed improvements support the research hypothesis within
the evaluated scenarios.

They do not establish statistically significant improvements
for a general student population.

## 6. Baseline Inclusion

The deadline-first baseline is included in the graduate
optimization candidate set.

The candidate selection process uses the defined lexicographic
optimization objectives to select the best feasible candidate.

Consequently, when the baseline is feasible, the optimizer
should not select a candidate that is worse according to those
objectives.

The absence of worse outcomes is therefore partly a property
of the algorithm's design.

The 13 improved scenarios provide evidence that alternative
candidate configurations improved the defined objectives
within the fixed dataset.

## 7. Candidate Search Limitations

The graduate optimization engine evaluates a maximum of
24 candidate schedules per scenario.

The bounded search reduces computational cost but limits
the explored solution space.

A better schedule may exist outside the evaluated candidates.

The algorithm does not guarantee global optimality.

## 8. Constraint Evaluation Limitations

A schedule is considered feasible when the implemented
constraint evaluator reports zero violations.

The evaluator checks the defined scheduling rules but is not
a formal proof of mathematical correctness.

Unanticipated input combinations, malformed data, timezone
changes, or implementation defects may affect the results.

## 9. Performance Measurement Limitations

The average optimization execution time of approximately
4.11 milliseconds was measured in the local development
test environment.

Runtime may vary depending on:

- Processor performance.
- Operating system.
- Flutter runtime configuration.
- Debug or release execution mode.
- Assignment count.
- Planning horizon.
- Candidate complexity.
- Device workload.

The recorded measurement is not an Android performance
benchmark.

## 10. Reproducibility

The experimental dataset uses fixed scenario inputs.

The dataset, evaluation runner, generated results, and
methodology are retained in the project repository.

The same scheduling implementation and scenario inputs should
produce equivalent scheduling measurements under consistent
time and timezone conditions.

Execution duration and generation timestamps may differ.

## 11. Personal Data and Privacy

The experimental dataset does not contain private student
academic records.

Personal optimization uses academic information loaded for
the authenticated student.

The optimization computation is performed locally.

Personal scheduling results are not included in the bundled
research dataset.

The system does not automatically extract or predict sensitive
personal characteristics.

## 12. Research Interpretation

The strongest supported conclusion is that the graduate
optimizer improved workload distribution while preserving
aggregate workload completion and assignment scheduling
completion compared with the baseline on the fixed dataset.

The experiment does not establish that students using the
application will achieve better grades, experience less stress,
or complete more assignments in practice.

Further research would be required to establish those outcomes.
