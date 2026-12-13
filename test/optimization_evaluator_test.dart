import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/optimization_metrics.dart';
import 'package:focusnflow/models/scheduling_input.dart';
import 'package:focusnflow/models/study_assignment.dart';
import 'package:focusnflow/models/study_plan.dart';
import 'package:focusnflow/services/optimization_evaluator.dart';

void main() {
  const evaluator = OptimizationEvaluator();

  final start = DateTime(2026, 12, 14, 8);
  final end = start.add(const Duration(days: 3));

  StudyAssignment assignment({
    String id = 'a1',
    int minutes = 120,
    AssignmentDifficulty difficulty = AssignmentDifficulty.medium,
    AssignmentStatus status = AssignmentStatus.pending,
    DateTime? deadline,
  }) {
    return StudyAssignment(
      id: id,
      title: 'Study Assignment',
      courseCode: 'CSC 6370',
      deadline: deadline ?? end,
      estimatedMinutes: minutes,
      difficulty: difficulty,
      status: status,
    );
  }

  StudyTimeWindow window(DateTime day) {
    return StudyTimeWindow(start: day, end: day.add(const Duration(hours: 4)));
  }

  SchedulingInput input({
    List<StudyAssignment>? assignments,
    List<StudyTimeWindow>? availability,
    List<StudyTimeWindow> occupied = const [],
  }) {
    return SchedulingInput(
      assignments: assignments ?? [assignment()],
      availableWindows:
          availability ??
          List.generate(3, (index) => window(start.add(Duration(days: index)))),
      occupiedWindows: occupied,
      planningStart: start,
      planningEnd: end,
    );
  }

  StudyBlock block({
    String id = 'a1',
    DateTime? time,
    int minutes = 60,
    StudyBlockType type = StudyBlockType.study,
  }) {
    final blockStart = time ?? start;

    return StudyBlock(
      assignmentId: id,
      title: 'Study Assignment',
      courseCode: 'CSC 6370',
      start: blockStart,
      end: blockStart.add(Duration(minutes: minutes)),
      type: type,
    );
  }

  StudyPlan plan({
    List<StudyBlock> blocks = const [],
    int required = 120,
    int total = 1,
    int completed = 0,
  }) {
    return StudyPlan(
      id: 'evaluation-plan',
      strategy: SchedulingStrategy.intelligent,
      generatedAt: start,
      planningStart: start,
      planningEnd: end,
      blocks: blocks,
      unscheduledAssignments: const [],
      totalRequiredMinutes: required,
      totalAssignments: total,
      fullyScheduledAssignments: completed,
    );
  }

  OptimizationMetrics evaluate({
    SchedulingInput? source,
    List<StudyBlock> blocks = const [],
    int violations = 0,
  }) {
    return evaluator.evaluate(
      input: source ?? input(),
      plan: plan(blocks: blocks),
      constraintViolations: violations,
    );
  }

  group('Statistical metrics', () {
    test('T1: Empty mean is zero', () {
      expect(OptimizationEvaluator.mean([]), 0);
    });

    test('T2: Calculates arithmetic mean', () {
      expect(OptimizationEvaluator.mean([30, 60, 90]), 60);
    });

    test('T3: Empty deviation is zero', () {
      expect(OptimizationEvaluator.standardDeviation([]), 0);
    });

    test('T4: Equal workload has zero imbalance', () {
      expect(OptimizationEvaluator.standardDeviation([60, 60, 60]), 0);
    });

    test('T5: Calculates population deviation', () {
      expect(
        OptimizationEvaluator.standardDeviation([0, 60, 120]),
        closeTo(48.9898, 0.001),
      );
    });

    test('T6: Includes zero-workload available days', () {
      expect(
        OptimizationEvaluator.standardDeviation([120, 0, 0]),
        closeTo(56.5685, 0.001),
      );
    });
  });

  group('Difficulty and deadline risk', () {
    test('T7: Easy difficulty weight is one', () {
      expect(
        OptimizationEvaluator.difficultyWeight(AssignmentDifficulty.easy),
        1,
      );
    });

    test('T8: Medium difficulty weight is two', () {
      expect(
        OptimizationEvaluator.difficultyWeight(AssignmentDifficulty.medium),
        2,
      );
    });

    test('T9: Hard difficulty weight is three', () {
      expect(
        OptimizationEvaluator.difficultyWeight(AssignmentDifficulty.hard),
        3,
      );
    });

    test('T10: Early completion has zero risk', () {
      expect(
        OptimizationEvaluator.completionRisk(
          deadline: end,
          completionTime: start,
          fullyScheduled: true,
        ),
        0,
      );
    });

    test('T11: Twelve-hour slack has half risk', () {
      expect(
        OptimizationEvaluator.completionRisk(
          deadline: end,
          completionTime: end.subtract(const Duration(hours: 12)),
          fullyScheduled: true,
        ),
        0.5,
      );
    });

    test('T12: Completion at deadline has full risk', () {
      expect(
        OptimizationEvaluator.completionRisk(
          deadline: end,
          completionTime: end,
          fullyScheduled: true,
        ),
        1,
      );
    });

    test('T13: Late completion has full risk', () {
      expect(
        OptimizationEvaluator.completionRisk(
          deadline: end,
          completionTime: end.add(const Duration(minutes: 1)),
          fullyScheduled: true,
        ),
        1,
      );
    });

    test('T14: Incomplete assignment has full risk', () {
      expect(
        OptimizationEvaluator.completionRisk(
          deadline: end,
          completionTime: start,
          fullyScheduled: false,
        ),
        1,
      );
    });

    test('T15: Missing completion time has full risk', () {
      expect(
        OptimizationEvaluator.completionRisk(
          deadline: end,
          completionTime: null,
          fullyScheduled: true,
        ),
        1,
      );
    });
  });

  group('Available study dates', () {
    test('T16: Identifies three available dates', () {
      expect(OptimizationEvaluator.availableDates(input()).length, 3);
    });

    test('T17: Excludes empty availability', () {
      expect(
        OptimizationEvaluator.availableDates(input(availability: [])),
        isEmpty,
      );
    });

    test('T18: Excludes dates outside the horizon', () {
      expect(
        OptimizationEvaluator.availableDates(
          input(availability: [window(end.add(const Duration(days: 1)))]),
        ),
        isEmpty,
      );
    });

    test('T19: Excludes fully occupied days', () {
      expect(
        OptimizationEvaluator.availableDates(input(occupied: [window(start)]))
            .length,
        2,
      );
    });

    test('T20: Splits availability around occupied time', () {
      final remaining = OptimizationEvaluator.subtractOccupied(window(start), [
        StudyTimeWindow(
          start: start.add(const Duration(hours: 1)),
          end: start.add(const Duration(hours: 2)),
        ),
      ]);

      expect(remaining.length, 2);
      expect(
        remaining.fold<int>(0, (sum, item) => sum + item.durationMinutes),
        180,
      );
    });

    test('T21: Excludes windows below minimum duration', () {
      expect(
        OptimizationEvaluator.availableDates(
          input(
            availability: [
              StudyTimeWindow(
                start: start,
                end: start.add(const Duration(minutes: 5)),
              ),
            ],
          ),
        ),
        isEmpty,
      );
    });
  });

  group('Schedule evaluation', () {
    test('T22: Calculates total required workload', () {
      expect(evaluate().requiredMinutes, 120);
    });

    test('T23: Calculates scheduled workload', () {
      expect(evaluate(blocks: [block()]).scheduledMinutes, 60);
    });

    test('T24: Calculates remaining workload', () {
      expect(evaluate(blocks: [block()]).unscheduledMinutes, 60);
    });

    test('T25: Calculates workload completion percentage', () {
      expect(evaluate(blocks: [block()]).workloadCompletionPercentage, 50);
    });

    test('T26: Counts fully scheduled assignments', () {
      expect(
        evaluate(blocks: [block(minutes: 120)]).fullyScheduledAssignments,
        1,
      );
    });

    test('T27: Excludes completed assignments', () {
      final metrics = evaluate(
        source: input(
          assignments: [assignment(status: AssignmentStatus.completed)],
        ),
      );

      expect(metrics.requiredMinutes, 0);
      expect(metrics.totalAssignments, 0);
      expect(metrics.deadlineRisk, 0);
    });

    test('T28: Excludes recovery breaks from study workload', () {
      final metrics = evaluate(
        blocks: [
          block(),
          block(
            id: '',
            time: start.add(const Duration(hours: 1)),
            minutes: 10,
            type: StudyBlockType.studyBreak,
          ),
        ],
      );

      expect(metrics.scheduledMinutes, 60);
      expect(metrics.peakDailyMinutes, 60);
    });

    test('T29: Calculates weighted study workload', () {
      final metrics = evaluate(
        source: input(
          assignments: [assignment(difficulty: AssignmentDifficulty.hard)],
        ),
        blocks: [block()],
      );

      expect(metrics.dailyWeightedMinutes.values.reduce((a, b) => a + b), 180);
    });

    test('T30: Calculates active study days', () {
      final metrics = evaluate(
        blocks: [
          block(),
          block(time: start.add(const Duration(days: 1))),
        ],
      );

      expect(metrics.activeStudyDays, 2);
      expect(metrics.availableStudyDays, 3);
    });

    test('T31: Preserves constraint violations', () {
      final metrics = evaluate(violations: 2);

      expect(metrics.constraintViolations, 2);
      expect(metrics.isFeasible, isFalse);
    });

    test('T32: Zero violations indicate feasibility', () {
      expect(evaluate().isFeasible, isTrue);
    });

    test('T33: Caps completion at required workload', () {
      final metrics = evaluate(blocks: [block(minutes: 180)], violations: 1);

      expect(metrics.scheduledMinutes, 120);
      expect(metrics.workloadCompletionPercentage, 100);
      expect(metrics.isFeasible, isFalse);
    });

    test('T34: Rejects negative violation counts', () {
      expect(() => evaluate(violations: -1), throwsArgumentError);
    });

    test('T35: Splits study minutes across midnight', () {
      final midnightBlock = block(
        time: DateTime(2026, 12, 14, 23, 30),
        minutes: 60,
      );

      final daily = <DateTime, int>{};
      final weighted = <DateTime, int>{};

      OptimizationEvaluator.addBlockMinutes(
        block: midnightBlock,
        weight: 2,
        dailyMinutes: daily,
        weightedMinutes: weighted,
      );

      expect(daily[DateTime(2026, 12, 14)], 30);
      expect(daily[DateTime(2026, 12, 15)], 30);
      expect(weighted[DateTime(2026, 12, 15)], 60);
    });
  });

  group('Optimization comparison', () {
    test('T36: Feasibility takes priority over completion', () {
      final feasible = evaluate();

      final infeasible = evaluate(blocks: [block(minutes: 120)], violations: 1);

      expect(OptimizationMetrics.compare(feasible, infeasible), lessThan(0));
    });

    test('T37: More scheduled workload is preferred', () {
      final partial = evaluate(blocks: [block()]);

      final complete = evaluate(blocks: [block(minutes: 120)]);

      expect(OptimizationMetrics.compare(complete, partial), lessThan(0));
    });

    test('T38: Balanced workload is preferred', () {
      final concentrated = evaluate(blocks: [block(minutes: 120)]);

      final balanced = evaluate(
        blocks: [
          block(),
          block(time: start.add(const Duration(days: 1))),
        ],
      );

      expect(
        balanced.workloadImbalance,
        lessThan(concentrated.workloadImbalance),
      );

      expect(OptimizationMetrics.compare(balanced, concentrated), lessThan(0));
    });

    test('T39: Identical metrics compare equally', () {
      final first = evaluate();
      final second = evaluate();

      expect(OptimizationMetrics.compare(first, second), 0);
    });

    test('T40: Exports evaluation metrics as JSON data', () {
      final data = evaluate(blocks: [block()]).toJson();

      expect(data['requiredMinutes'], 120);
      expect(data['scheduledMinutes'], 60);
      expect(data['isFeasible'], isTrue);
      expect(data['dailyStudyMinutes'], isA<Map>());
    });
  });
}
