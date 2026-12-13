
# FocusNFlow Featured AI: Intelligent Study Planner

## 1. Overview

The Intelligent Study Planner helps students organize their academic workload by generating personalized study schedules based on their assignments, deadlines, availability, difficulty levels, prerequisites, and existing study sessions.

The goal is to reduce the manual effort required to organize academic tasks while producing schedules that respect students' available study time.

## 2. Problem Statement

Students often have multiple assignments with competing deadlines. Traditional calendars require students to manually determine when to work on each assignment.

Scheduling becomes more difficult when assignments have different estimated durations, difficulty levels, and prerequisite relationships.

FocusNFlow addresses this problem using an intelligent, constraint-based scheduling approach.

## 3. AI Approach

The application uses a deterministic heuristic scheduling algorithm implemented in Dart.

The algorithm evaluates academic workload and scheduling constraints to generate personalized study plans.

The implementation does not require an external large language model, paid AI API, or internet connection to execute the scheduling algorithm once the required input data is available.

This approach was selected because it provides explainable scheduling decisions, reproducible results, and improved privacy.

## 4. Scheduling Inputs

The scheduling engine considers:

- Pending assignments
- Assignment deadlines
- Estimated completion durations
- Assignment difficulty levels
- Assignment prerequisites
- Student availability
- Accepted group study sessions
- Planning period
- Maximum daily study duration
- Preferred study block duration
- Minimum study block duration
- Recovery break duration

Completed assignments are excluded from the remaining workload.

## 5. Scheduling Strategies

### Deadline-First Baseline

The baseline strategy prioritizes assignments according to their deadlines.

It provides a conventional scheduling approach against which the intelligent strategy can be evaluated.

### Intelligent Scheduling

The intelligent strategy considers additional workload characteristics, including assignment difficulty, remaining workload, urgency, and prerequisite relationships.

Both strategies must respect the applicable hard scheduling constraints.

The intelligent strategy is not assumed to outperform the baseline in every scenario. Their actual results are compared using the scheduling evaluator.

## 6. Hard Scheduling Constraints

Generated schedules must respect the following constraints:

- Study blocks must remain within the planning period.
- Study blocks must respect student availability.
- Study blocks must not overlap.
- Study blocks must avoid occupied time windows.
- Assignments must not be scheduled after their deadlines.
- Daily study duration must respect the configured limit.
- Prerequisites must be satisfied before dependent assignments.
- Scheduled workload must not exceed the required workload.

The scheduling evaluator checks generated plans for constraint violations.

## 7. Explainability

The application provides explanations for scheduling decisions and identifies assignments that could not be fully scheduled.

Possible reasons include:

- Passed deadlines
- Insufficient availability
- Daily study limits
- Missing prerequisites
- Incomplete prerequisites
- Circular dependencies
- Planning horizon restrictions
- Invalid assignment information

The application does not silently discard unscheduled workload.

## 8. Scheduling Evaluation

The application evaluates generated schedules using:

- Scheduled study minutes
- Unscheduled study minutes
- Workload scheduling percentage
- Fully scheduled assignment count
- Assignment completion percentage
- Scheduling constraint violations
- Overall schedule feasibility

Students can switch between the intelligent and deadline-first strategies and compare their results.

## 9. Firestore Persistence

Generated study plans can be saved to:

users/{userId}/study_plans/{planId}

Saved plans contain the selected scheduling strategy, planning period, study blocks, recovery breaks, unscheduled assignments, and workload information.

Saved plans are immutable historical snapshots.

Students can retrieve and delete their own saved plans.

## 10. Security and Privacy

Scheduling computations are performed locally using Dart.

Academic workload information is not transmitted to an external AI provider.

Firebase Authentication identifies the current student.

Firestore security rules restrict saved study plan access to the account owner.

The application performs detailed scheduling validation before saving a plan.

## 11. Testing

The implementation was verified using automated Flutter tests, Firebase Emulator integration tests, and manual application testing.

Testing covered assignment management, scheduling constraints, baseline comparison, planner interaction, Firestore persistence, and account isolation.

## 12. Graduate Research Extension

The next implementation stage will extend the intelligent scheduling approach through additional optimization experiments, fixed evaluation scenarios, workload balancing metrics, and systematic comparison against the deadline-first baseline.
