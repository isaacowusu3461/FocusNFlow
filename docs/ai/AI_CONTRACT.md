
# FocusNFlow AI Feature Contract

## Feature Name

Intelligent Study Planner

## Objective

Generate personalized academic study schedules that maximize feasible workload completion while respecting student availability, assignment deadlines, prerequisite relationships, and configured study limits.

## AI Method

Deterministic heuristic scheduling and constraint-based planning.

## Input Contract

| Input | Type | Description |
|---|---|---|
| Assignments | List | Pending and completed academic assignments |
| Deadline | DateTime | Assignment submission deadline |
| Estimated duration | Integer | Required study minutes |
| Difficulty | Enumeration | Easy, medium, or hard |
| Prerequisites | List | Assignment dependency identifiers |
| Available windows | List | Student availability periods |
| Occupied windows | List | Existing scheduling commitments |
| Planning start | DateTime | Beginning of planning period |
| Planning end | DateTime | End of planning period |
| Daily study limit | Integer | Maximum daily study minutes |
| Preferred block duration | Integer | Preferred study block length |
| Minimum block duration | Integer | Minimum scheduling block length |
| Break duration | Integer | Configured recovery break length |

## Output Contract

| Output | Description |
|---|---|
| Scheduling strategy | Intelligent or deadline-first |
| Study blocks | Scheduled assignment work periods |
| Recovery breaks | Scheduled break periods |
| Unscheduled assignments | Workload that could not be scheduled |
| Scheduling explanations | Reasons for scheduling decisions |
| Required workload | Total required study minutes |
| Scheduled workload | Total allocated study minutes |
| Remaining workload | Unallocated study minutes |
| Completion percentage | Percentage of assignments fully scheduled |
| Workload percentage | Percentage of required minutes scheduled |
| Constraint evaluation | Detected scheduling violations |
| Feasibility | Whether the schedule satisfies evaluated hard constraints |

## Data Sources

The scheduling engine uses:

1. Student-created assignment records.
2. Student profile availability preferences.
3. Accepted group study sessions.
4. User-selected planning preferences.

Assignment records, profiles, and group study sessions are retrieved through Firebase Firestore.

No external AI training dataset is required.

## Baseline

The deadline-first scheduling strategy serves as the baseline.

The baseline and intelligent strategies are evaluated using the same scheduling input and applicable hard constraints.

## Evaluation Metrics

### Workload Scheduling Percentage

Scheduled study minutes divided by total required study minutes, multiplied by 100.

### Assignment Completion Percentage

Fully scheduled assignments divided by total pending assignments, multiplied by 100.

### Remaining Workload

Total required study minutes minus scheduled study minutes.

### Constraint Violations

The number of scheduling violations identified by the scheduling evaluator.

### Feasibility

A schedule is considered feasible when no evaluated hard constraints are violated.

A feasible schedule may still contain unscheduled assignments.

## Fixed Evaluation Scenarios

| ID | Scenario | Expected Behavior |
|---|---|---|
| AI-01 | Single assignment with sufficient availability | Entire workload scheduled |
| AI-02 | Multiple competing deadlines | Deadline constraints respected |
| AI-03 | Insufficient availability | Partial schedule and remaining workload reported |
| AI-04 | Completed assignments | Completed workload excluded |
| AI-05 | Existing study session | Occupied time avoided |
| AI-06 | Daily study limit | Daily allocation remains within limit |
| AI-07 | Assignment prerequisite | Prerequisite scheduled before dependent assignment |
| AI-08 | Missing prerequisite | Dependent workload reported as unscheduled |
| AI-09 | Circular dependency | Affected workload reported without infinite processing |
| AI-10 | Passed deadline | Overdue assignment reported without invalid scheduling |
| AI-11 | Empty availability | No invalid study blocks generated |
| AI-12 | Empty workload | Empty schedule handled safely |
| AI-13 | Recovery breaks | Configured breaks respected where applicable |
| AI-14 | Baseline comparison | Both strategies evaluated using identical input |
| AI-15 | Repeated generation | Deterministic results for identical fixed input |

These scenarios define expected behavior. Detailed numerical optimization results will be recorded during the graduate evaluation stage.

## Fallback Behavior

When a complete schedule cannot be generated, the application returns a feasible partial schedule where possible.

Remaining workload is reported with explanations.

When no feasible study blocks can be generated, the application displays the unscheduled workload instead of creating invalid scheduling blocks.

The deadline-first strategy remains available as an alternative planning approach.

## Acceptance Criteria

- Valid assignment information can be provided to the scheduling engine.
- Generated study blocks respect evaluated hard constraints.
- Unscheduled workload is explicitly reported.
- Scheduling decisions include explanations.
- Both scheduling strategies can be evaluated and compared.
- Feasible nonempty study plans can be saved.
- Invalid schedules are rejected by application-level validation.
- Saved schedules remain private to the authenticated student.
- Saved schedules can be retrieved after restarting the application.
