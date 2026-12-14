
# FocusNFlow — Research References and Prior Art

## 1. Research Problem

College students must organize academic tasks while
managing deadlines, limited availability, prerequisite
relationships, and competing responsibilities.

A scheduling approach that prioritizes deadlines alone
may not adequately distribute study workload.

FocusNFlow investigates whether constrained scheduling
optimization can improve workload distribution while
preserving feasibility and assignment completion.

## 2. Research Question

Can bounded constrained scheduling optimization improve
study workload distribution compared with deadline-first
scheduling without reducing feasibility or assignment
completion?

## 3. Relevant Scheduling Approaches

### 3.1 Earliest Deadline First

Earliest Deadline First prioritizes tasks according
to their deadlines.

Deadline-based scheduling is relevant to FocusNFlow
because academic assignments have completion deadlines.

The project uses a deadline-first heuristic as its
comparison baseline.

The academic scheduling problem differs from traditional
real-time processor scheduling because it includes
availability windows, study breaks, task difficulty,
prerequisites, and workload preferences.

Reference:

Liu, C. L., and Layland, J. W. (1973).
Scheduling Algorithms for Multiprogramming in a
Hard-Real-Time Environment.
Journal of the ACM, 20(1), 46–61.

https://doi.org/10.1145/321738.321743

### 3.2 Constraint-Based Scheduling

Constraint-based scheduling represents scheduling
requirements explicitly.

Examples include task precedence, available resources,
time restrictions, and non-overlapping activities.

FocusNFlow uses explicit scheduling constraints to
evaluate generated academic study plans.

Reference:

Google OR-Tools.
Scheduling Documentation.

https://developers.google.com/optimization/scheduling

OR-Tools is referenced as an alternative scheduling
approach. It is not used as a dependency in the
current FocusNFlow implementation.

### 3.3 Multi-Objective Scheduling

Scheduling problems may involve competing objectives.

For example, a schedule may need to balance deadline
risk, task completion, workload distribution, and
resource availability.

FocusNFlow evaluates candidate schedules using
prioritized optimization objectives.

The implementation uses bounded heuristic candidate
search rather than a general-purpose optimization
solver.

## 4. Comparison of Approaches

| Approach | Strength | Limitation |
|---|---|---|
| Deadline-first scheduling | Simple and explainable | May concentrate workload |
| Intelligent heuristic scheduling | Considers multiple task characteristics | Heuristic decisions may be suboptimal |
| General-purpose constraint solver | Supports formal constraint modeling | Additional integration and modeling complexity |
| FocusNFlow graduate optimization | Local, bounded and explainable candidate evaluation | Does not guarantee global optimality |
| External generative AI | Flexible natural language interaction | Requires additional validation and privacy controls |

This comparison describes technical characteristics.

Only the three implemented FocusNFlow scheduling
strategies were included in the empirical evaluation.

## 5. Project Contribution

FocusNFlow combines academic organization and
collaborative study features with an explainable
local scheduling system.

The graduate contribution is a bounded candidate
optimization approach that evaluates alternative
study schedules using prioritized objectives.

The contribution is an application-specific
implementation and evaluation rather than a claim
of a new general-purpose scheduling algorithm.

## 6. Evaluation Findings

The fixed synthetic evaluation included 20 scenarios.

Compared with the deadline-first baseline, the
graduate optimizer achieved:

- 63.09% lower average workload imbalance.
- 61.87% lower difficulty-weighted imbalance.
- 38.31% lower average peak daily workload.

All 20 selected optimized schedules were feasible.

Assignment completion and deadline risk matched
the deadline-first baseline.

The findings support improved workload distribution
under the evaluated synthetic conditions.

They do not establish improved academic outcomes
or universal superiority over other scheduling
algorithms.

## 7. Technical Documentation References

### Flutter

Flutter documentation:

https://docs.flutter.dev/

Flutter architecture guidance:

https://docs.flutter.dev/app-architecture

Flutter testing documentation:

https://docs.flutter.dev/testing

Flutter performance documentation:

https://docs.flutter.dev/perf

Flutter accessibility documentation:

https://docs.flutter.dev/ui/accessibility-and-internationalization/accessibility

### Riverpod

Riverpod documentation:

https://riverpod.dev/

### Firebase

Firebase Flutter setup:

https://firebase.google.com/docs/flutter/setup

Firebase Authentication:

https://firebase.google.com/docs/auth

Cloud Firestore:

https://firebase.google.com/docs/firestore

Firebase Security Rules:

https://firebase.google.com/docs/rules

Cloud Storage:

https://firebase.google.com/docs/storage

Cloud Messaging:

https://firebase.google.com/docs/cloud-messaging

Cloud Functions:

https://firebase.google.com/docs/functions

Remote Config:

https://firebase.google.com/docs/remote-config

Google Analytics for Firebase:

https://firebase.google.com/docs/analytics

Crashlytics:

https://firebase.google.com/docs/crashlytics

Firebase Emulator Suite:

https://firebase.google.com/docs/emulator-suite

### Version Control

GitHub documentation:

https://docs.github.com/

## 8. Ethical Considerations

Scheduling recommendations depend on the quality
and completeness of user-provided information.

The application does not assume that all students
have identical availability, learning preferences,
or personal responsibilities.

The scheduling algorithms execute locally to reduce
unnecessary disclosure of academic information.

Synthetic research data is used instead of private
student records.

## 9. Threats to Validity

The evaluation is limited by:

- Synthetic scheduling scenarios.
- A bounded candidate search.
- User-defined task difficulty.
- Simplified workload metrics.
- Absence of longitudinal student outcome data.
- Absence of empirical comparisons with external
  optimization solvers.
- Runtime measurements from a single development
  environment.

## 10. Future Research

Future evaluation could compare the implemented
optimizer against a formal constraint solver,
increase dataset diversity, and investigate
performance under larger scheduling workloads.

A real-world usability study could examine whether
students find the generated plans understandable,
practical, and useful.

Such a study would require appropriate consent,
privacy protection, and research procedures.

## 11. Supporting Research Artifacts

- AI_FEATURE.md
- AI_CONTRACT.md
- AI_LIMITATIONS.md
- OPTIMIZATION_MODEL.md
- GRADUATE_FEATURE.md
- evaluation/METHODOLOGY.md
- evaluation/RESEARCH_REPORT.md
- evaluation/RESULTS.md
- evaluation/THREATS_TO_VALIDITY.md
- evaluation/dataset.json
- evaluation/results.json
- evaluation/results.csv
