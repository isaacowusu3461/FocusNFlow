
# FocusNFlow Graduate Research Report

## 1. Project Information

Project: FocusNFlow — Campus Study Organizer

Student: Isaac Owusu

Course: CSC 6360 — Mobile App Development

Institution: Georgia State University

Semester: Fall 2026

Research Area: Constraint-Based Academic Scheduling and Workload Optimization

## 2. Abstract

FocusNFlow is a mobile application designed to help students organize
academic assignments, discover study resources, coordinate group
activities, and manage their study time.

The graduate research component investigates whether a bounded
constraint-based optimization algorithm can distribute academic
workload more evenly than a traditional deadline-first scheduling
algorithm.

Three scheduling strategies were evaluated using 20 fixed synthetic
academic scenarios: deadline-first scheduling, intelligent priority-based
scheduling, and graduate workload optimization.

The optimized strategy improved the defined scheduling objectives in
13 scenarios and matched the baseline in seven scenarios. All 20
optimized schedules were feasible according to the implemented
constraint evaluator.

Compared with the deadline-first baseline, graduate optimization
reduced average daily workload imbalance by approximately 63.09%,
difficulty-weighted workload imbalance by approximately 61.87%,
and average peak daily study workload by approximately 38.31%.

These improvements were achieved without reducing aggregate workload
completion, assignment completion, or increasing the aggregate
deadline risk score compared with the baseline.

The results demonstrate the potential of bounded heuristic optimization
for improving academic workload distribution under defined scheduling
constraints.

## 3. Background and Motivation

Students often manage multiple assignments with different deadlines,
difficulty levels, estimated completion times, and prerequisites.

Traditional task management applications usually organize assignments
by deadline or priority. Although these approaches are useful, they
do not necessarily distribute academic workload evenly across the
available study period.

For example, a student may complete several assignments early in
the week while leaving other available study days unused.

FocusNFlow addresses this problem by generating study schedules
that consider academic workload, available study periods, accepted
group sessions, assignment prerequisites, daily study limits,
and recovery breaks.

The graduate feature extends the original scheduling engine by
evaluating multiple candidate configurations and selecting the
best feasible schedule according to a defined optimization objective.

## 4. Research Question

Can a bounded constraint-based scheduling algorithm improve
academic workload distribution compared with deadline-first
scheduling without reducing assignment completion or violating
the original scheduling constraints?

## 5. Research Hypothesis

The graduate optimization algorithm is expected to reduce daily
workload imbalance and difficulty-weighted workload imbalance
while maintaining scheduling feasibility and avoiding deterioration
in the primary scheduling objectives.

The hypothesis is evaluated using a fixed synthetic dataset rather
than real student academic records.

## 6. Scheduling Strategies

### 6.1 Deadline-First Baseline

The baseline prioritizes pending assignments according to their
deadlines.

Assignments with earlier deadlines receive scheduling priority
when they are eligible for allocation.

The baseline provides a straightforward reference against which
the other scheduling strategies can be evaluated.

### 6.2 Intelligent Priority-Based Scheduling

The intelligent scheduling strategy considers additional factors,
including:

- Deadline urgency.
- Assignment difficulty.
- Remaining estimated workload.
- Available scheduling flexibility.
- Assignment prerequisites.

The strategy calculates a priority score and selects eligible
assignments according to that score.

This approach considers more information than deadline-first
scheduling, but it remains a greedy scheduling algorithm.

### 6.3 Graduate Workload Optimization

The graduate optimization strategy evaluates multiple candidate
schedules generated using different daily workload limits,
study block durations, and scheduling strategies.

The original deadline-first and intelligent schedules are included
in the candidate set.

Every candidate is evaluated against the original scheduling
constraints.

Candidates containing detected constraint violations are rejected.

The best feasible candidate is selected using a lexicographic
comparison of the optimization objectives.

The search evaluates a maximum of 24 candidates per scenario.

The algorithm is a bounded heuristic optimization method.
It does not guarantee a globally optimal solution.

## 7. Scheduling Constraints

The scheduling system considers the following constraints:

1. Study blocks must remain within the planning horizon.
2. Study blocks must occur within available study periods.
3. Study blocks must not overlap accepted study sessions.
4. Scheduled assignment work must respect assignment deadlines.
5. Study blocks must not overlap one another.
6. Daily study workload must not exceed the original daily limit.
7. Assignment prerequisites must be satisfied before dependent work.
8. Required recovery breaks must be respected.
9. Scheduled work must not exceed the assignment's estimated workload.
10. Study block durations must satisfy the applicable duration rules.

Assignments that cannot be scheduled are reported as unscheduled
work rather than being placed into an invalid schedule.

## 8. Optimization Objectives

The graduate optimization algorithm compares candidate schedules
using the following objective order:

1. Minimize detected constraint violations.
2. Minimize unscheduled workload.
3. Minimize the number of incompletely scheduled assignments.
4. Minimize the deadline risk score.
5. Minimize difficulty-weighted workload imbalance.
6. Minimize daily workload imbalance.
7. Minimize peak daily study workload.

The ordering ensures that workload balance does not take priority
over scheduling feasibility and the primary academic objectives.

## 9. Evaluation Metrics

### 9.1 Workload Completion

Workload completion measures the percentage of required academic
study minutes that are successfully scheduled.

Workload Completion (%) =
(Scheduled Minutes / Required Minutes) * 100

### 9.2 Assignment Completion

Assignment completion measures the percentage of pending
assignments whose estimated workload is fully scheduled.

Assignment Completion (%) =
(Fully Scheduled Assignments / Pending Assignments) * 100

A fully scheduled assignment is not necessarily an assignment
that a student has actually completed.

### 9.3 Daily Workload Imbalance

Daily workload imbalance is measured using the population standard
deviation of scheduled study minutes across available study days.

A lower value indicates a more evenly distributed study workload.

### 9.4 Difficulty-Weighted Workload Imbalance

Difficulty-weighted workload imbalance considers both scheduled
study duration and assignment difficulty.

The difficulty weights are:

- Easy: 1
- Medium: 2
- Hard: 3

The weighted daily workload is calculated by multiplying scheduled
study minutes by the corresponding assignment difficulty weight.

Population standard deviation is then used to measure variation
across available study days.

These weights are simplified modeling assumptions and are not
validated measurements of cognitive load.

### 9.5 Deadline Risk

Deadline risk is a heuristic score based on the amount of time
remaining between scheduled assignment completion and its deadline.

The implementation uses a 24-hour risk window.

Assignments that are not fully scheduled receive the maximum
risk score.

A lower score indicates greater scheduling slack.

This metric is not a calibrated probability that a student will
miss an academic deadline.

### 9.6 Constraint Violations

The constraint evaluator counts detected violations of the
implemented scheduling rules.

A candidate is considered feasible when the evaluator reports
zero constraint violations.

### 9.7 Execution Time

Execution time measures the duration of the graduate optimization
search and evaluation process.

The recorded measurements were obtained in the local development
test environment.

They should not be interpreted as Android device benchmarks.

## 10. Experimental Methodology

The experiment uses a fixed dataset containing 20 synthetic
academic scheduling scenarios.

Dataset version: 1.0.0

The scenarios cover:

- Single assignments.
- Multiple competing deadlines.
- Different assignment difficulty levels.
- Heavy and light academic workloads.
- Insufficient availability.
- Accepted study session conflicts.
- Assignment prerequisite chains.
- Multiple prerequisites.
- Missing prerequisites.
- Circular dependencies.
- Overdue assignments.
- Previously completed assignments.
- Empty academic workloads.
- No available study time.
- Restricted daily study limits.
- Fragmented study availability.
- Extended recovery breaks.
- Unequal daily workloads.
- Combined scheduling constraints.

Each scenario is evaluated using all three scheduling strategies.

The original scenario inputs are retained for constraint evaluation.

The experiment produces 60 strategy-level results.

No private student academic records are included in the dataset.

## 11. Experimental Results

The following measurements were obtained from the verified
graduate evaluation execution on December 13, 2026.

### 11.1 Overall Strategy Comparison

| Metric | Deadline-First | Intelligent | Graduate Optimized |
|---|---:|---:|---:|
| Required minutes | 7710 | 7710 | 7710 |
| Scheduled minutes | 5925 | 5925 | 5925 |
| Unscheduled minutes | 1785 | 1785 | 1785 |
| Pending assignments | 49 | 49 | 49 |
| Fully scheduled assignments | 38 | 33 | 38 |
| Workload completion | 76.85% | 76.85% | 76.85% |
| Assignment completion | 77.55% | 67.35% | 77.55% |
| Average deadline risk | 0.2755 | 0.3452 | 0.2755 |
| Average workload imbalance | 45.80 | 46.10 | 16.90 |
| Average difficulty-weighted imbalance | 101.28 | 101.39 | 38.62 |
| Average peak daily minutes | 130.53 | 130.79 | 80.53 |
| Constraint violations | 0 | 0 | 0 |
| Feasible scenarios | 20 | 20 | 20 |

### 11.2 Optimization Outcomes

| Outcome | Result |
|---|---:|
| Experimental scenarios | 20 |
| Improved over baseline | 13 |
| Matched baseline | 7 |
| Worse than baseline | 0 |
| Improvement rate | 65% |
| Feasible optimized scenarios | 20 |
| Total candidates evaluated | 428 |
| Rejected candidates | 78 |
| Feasible candidates | 350 |
| Average optimization time | 4.10745 ms |

## 12. Analysis of Research Findings

### 12.1 Daily Workload Distribution

The graduate optimization algorithm reduced average daily workload
imbalance from approximately 45.80 to 16.90.

This represents a reduction of approximately 63.09% compared
with the deadline-first baseline.

The result indicates that the optimized strategy distributed
scheduled study time more evenly across available study days.

### 12.2 Difficulty-Weighted Workload Distribution

Average difficulty-weighted workload imbalance decreased from
approximately 101.28 to 38.62.

This represents a reduction of approximately 61.87%.

The result suggests that the optimizer improved the distribution
of modeled assignment difficulty as well as study duration.

However, the difficulty weights are simplified assumptions and
do not establish improvements in actual cognitive performance.

### 12.3 Peak Daily Study Workload

Average peak daily study workload decreased from approximately
130.53 minutes to 80.53 minutes.

This represents a reduction of approximately 38.31%, equivalent
to 50 fewer minutes in the average peak daily workload.

The optimizer therefore reduced the concentration of study
activities on the busiest available study day.

### 12.4 Workload Completion

All three strategies scheduled 5925 of the 7710 required minutes.

The graduate optimizer did not increase aggregate scheduled
workload compared with the baseline.

Its primary improvement was the distribution of the same
scheduled workload.

### 12.5 Assignment Completion

The baseline and graduate optimizer fully scheduled 38 of the
49 pending assignments.

The intelligent strategy fully scheduled 33 assignments.

Although the intelligent strategy scheduled the same total
number of minutes, it distributed those minutes across assignments
in a way that resulted in fewer fully scheduled assignments.

This demonstrates that additional priority factors do not
automatically produce better outcomes.

The graduate optimizer preserves the baseline as a candidate
and evaluates alternatives before selecting a result.

### 12.6 Deadline Risk

The baseline and graduate optimizer achieved the same aggregate
average deadline risk score of approximately 0.2755.

The intelligent strategy achieved a higher average risk score
of approximately 0.3452.

The graduate optimization results show that workload balance
can be improved without increasing the measured aggregate
deadline risk compared with the baseline.

### 12.7 Scheduling Feasibility

All 20 selected graduate schedules contained zero detected
constraint violations.

The optimizer rejected 78 of the 428 evaluated candidates.

This demonstrates the importance of independently evaluating
candidate schedules against the original scheduling constraints.

Feasibility does not mean that all required assignments were
fully scheduled.

### 12.8 Computational Performance

The average measured optimization execution time was
approximately 4.11 milliseconds.

The bounded candidate search limits the number of schedules
evaluated for each optimization request.

The measured runtime suggests that the tested synthetic
workloads can be processed efficiently in the local development
environment.

Additional Android device benchmarks would be required to
establish mobile runtime performance.

## 13. Hypothesis Evaluation

The experimental results support the research hypothesis within
the scope of the fixed synthetic dataset.

The graduate optimization algorithm reduced average workload
imbalance, difficulty-weighted workload imbalance, and peak
daily workload while maintaining aggregate workload completion,
assignment completion, and deadline risk relative to the baseline.

The optimized strategy improved the defined lexicographic
objectives in 13 scenarios and matched the baseline in seven.

However, the baseline is included in the candidate set.
Therefore, the absence of worse outcomes is partly a property
of the candidate selection design.

The findings are descriptive experimental results rather than
evidence of statistically significant improvements across a
general student population.

## 14. Graduate-Level Contribution

The graduate contribution consists of:

- A formal constrained academic scheduling model.
- Multiple scheduling strategies.
- A bounded candidate search algorithm.
- Lexicographic optimization objectives.
- Independent candidate constraint evaluation.
- Difficulty-weighted workload measurements.
- Deadline risk evaluation.
- Reproducible synthetic experimental scenarios.
- Automated research evidence generation.
- An interactive mobile optimization interface.
- Transparent comparison of scheduling strategies.
- Explanations for selected optimization results.

The contribution extends beyond displaying academic tasks by
evaluating alternative schedules and measuring their quality.

## 15. Mobile Application Integration

The graduate optimization feature is available through the
FocusNFlow dashboard's More menu.

The Graduate Study Optimizer contains two sections:

### Personal Plan

Students can generate optimized schedules using their pending
assignments, profile availability, accepted study sessions,
and selected scheduling preferences.

The interface displays:

- Scheduling feasibility.
- Scheduled and unscheduled workload.
- Assignment completion.
- Deadline risk.
- Daily workload imbalance.
- Difficulty-weighted workload imbalance.
- Candidate search statistics.
- Execution duration.
- Optimization explanations.
- Scheduled study blocks and recovery breaks.

### Research Results

The research section displays the verified experimental
measurements generated from the fixed synthetic dataset.

The application loads a bundled research summary derived
from the generated results.json file.

Research results are displayed separately from personal
student scheduling results.

## 16. Ethical Considerations

The graduate scheduling feature uses user-provided academic
information and profile preferences.

Personal optimization is performed locally within the
application.

The experimental dataset contains synthetic information rather
than real student records.

The system does not claim to diagnose stress, fatigue,
mental health conditions, or learning disabilities.

Difficulty and recovery-break preferences are scheduling
parameters rather than medical recommendations.

Students retain control over their schedules and can change
their preferences or disregard generated recommendations.

## 17. Limitations

The current implementation has several limitations:

- The evaluation dataset contains 20 synthetic scenarios.
- The optimization search is bounded and heuristic.
- Global optimality is not guaranteed.
- Assignment duration estimates are provided by students.
- Difficulty weights are simplified assumptions.
- Deadline risk is not a calibrated probability.
- The system does not measure actual assignment completion.
- No real student academic performance study was conducted.
- Execution time was measured in the development environment.
- Personal graduate optimization results are held in memory.
- The research asset represents a fixed experimental execution.
- Personal schedules are snapshots of the loaded academic data.
- Automatic syllabus parsing is not implemented.
- Historical learning-pattern prediction is not implemented.
- The constraint evaluator is not a formal mathematical proof
  of correctness.

These limitations define the scope of the research findings.

## 18. Future Work

Future improvements could include:

- Evaluation using larger and more diverse datasets.
- Consented studies involving real student scheduling behavior.
- Comparison with additional scheduling algorithms.
- Formal optimization using constraint programming.
- Adaptive assignment duration estimation.
- Automatic syllabus deadline extraction.
- Learning-pattern analysis based on study history.
- Personalized study resource recommendations.
- Persistent graduate optimization history.
- Android device performance benchmarks.
- Additional accessibility and usability evaluations.

## 19. Conclusion

The graduate research component of FocusNFlow demonstrates how
constraint-based optimization can improve the distribution of
academic study workload.

Across 20 fixed experimental scenarios, the optimizer improved
the defined scheduling objectives in 65% of cases and matched
the baseline in the remaining 35%.

The optimizer reduced average workload imbalance by approximately
63.09%, difficulty-weighted imbalance by approximately 61.87%,
and average peak daily study workload by approximately 38.31%.

These improvements were achieved without reducing aggregate
workload completion or assignment completion compared with
the deadline-first baseline.

All selected optimized schedules satisfied the implemented
constraint evaluator.

The results support further investigation of constraint-based
academic scheduling while acknowledging the limitations of
synthetic evaluation data and bounded heuristic optimization.

## 20. Reproduction Instructions

Run the fixed dataset tests:

    flutter test test/evaluation_dataset_test.dart

Run the evaluation runner tests:

    flutter test test/evaluation_runner_test.dart

Execute the complete research experiment:

    RUN_GRADUATE_EVALUATION=1 flutter test \
      test/run_graduate_evaluation_test.dart \
      --reporter expanded

Generated research evidence:

- docs/ai/evaluation/dataset.json
- docs/ai/evaluation/results.json
- docs/ai/evaluation/results.csv
- docs/ai/evaluation/RESULTS.md

Research methodology:

- docs/ai/OPTIMIZATION_MODEL.md
- docs/ai/evaluation/METHODOLOGY.md
- docs/ai/evaluation/THREATS_TO_VALIDITY.md

Mobile research summary:

- assets/evaluation/research_summary.json

Execution duration and generation timestamps may differ
between experimental executions.
