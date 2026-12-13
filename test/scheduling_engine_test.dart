import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/models/scheduling_input.dart';
import 'package:focusnflow/models/study_assignment.dart';
import 'package:focusnflow/models/study_plan.dart';
import 'package:focusnflow/services/scheduling_engine.dart';
import 'package:focusnflow/services/scheduling_evaluator.dart';

void main() {
  const engine = SchedulingEngine();
  const evaluator = SchedulingEvaluator();

  final start = DateTime(2026, 12, 14, 9);
  final end = DateTime(2026, 12, 14, 17);

  StudyAssignment task({
    String id = 'a',
    int minutes = 60,
    DateTime? deadline,
    List<String> prerequisites = const [],
    AssignmentDifficulty difficulty = AssignmentDifficulty.medium,
    AssignmentStatus status = AssignmentStatus.pending,
  }) {
    return StudyAssignment(
      id: id,
      title: 'Assignment $id',
      courseCode: 'CSC 6370',
      deadline: deadline ?? end,
      estimatedMinutes: minutes,
      prerequisiteIds: prerequisites,
      difficulty: difficulty,
      status: status,
    );
  }

  StudyTimeWindow window(int from, int to, {int day = 14}) {
    return StudyTimeWindow(
      start: DateTime(2026, 12, day, from),
      end: DateTime(2026, 12, day, to),
    );
  }

  SchedulingInput input(
    List<StudyAssignment> assignments, {
    List<StudyTimeWindow>? available,
    List<StudyTimeWindow> occupied = const [],
    DateTime? planningEnd,
    int dailyLimit = 240,
    int blockMinutes = 60,
    int breakMinutes = 10,
  }) {
    return SchedulingInput(
      assignments: assignments,
      availableWindows: available ?? [window(9, 17)],
      occupiedWindows: occupied,
      planningStart: start,
      planningEnd: planningEnd ?? end,
      maxStudyMinutesPerDay: dailyLimit,
      preferredBlockMinutes: blockMinutes,
      breakMinutes: breakMinutes,
    );
  }

  List<StudyBlock> studyBlocks(StudyPlan plan) {
    return plan.blocks.where((block) => block.isStudyBlock).toList();
  }

  group('Basic scheduling', () {
    test('T1: Handles an empty assignment list', () {
      final plan = engine.generate(input([]));

      expect(plan.blocks, isEmpty);
      expect(plan.isFullyScheduled, isTrue);
    });

    test('T2: Schedules a single assignment', () {
      final plan = engine.generate(input([task()]));

      expect(plan.scheduledStudyMinutes, 60);
      expect(plan.isFullyScheduled, isTrue);
    });

    test('T3: Excludes completed assignments', () {
      final plan = engine.generate(
        input([task(status: AssignmentStatus.completed)]),
      );

      expect(plan.blocks, isEmpty);
      expect(plan.totalAssignments, 0);
    });

    test('T4: Splits a long assignment into study blocks', () {
      final plan = engine.generate(input([task(minutes: 120)]));

      expect(studyBlocks(plan).length, 2);
      expect(plan.scheduledStudyMinutes, 120);
    });

    test('T5: Inserts a break between study blocks', () {
      final plan = engine.generate(input([task(minutes: 120)]));

      expect(plan.scheduledBreakMinutes, 10);
    });

    test('T6: Supports zero-minute breaks', () {
      final plan = engine.generate(
        input([task(minutes: 120)], breakMinutes: 0),
      );

      expect(plan.scheduledBreakMinutes, 0);
      expect(plan.isFullyScheduled, isTrue);
    });

    test('T7: Allows a short final study block', () {
      final plan = engine.generate(input([task(minutes: 65)]));

      expect(studyBlocks(plan).last.durationMinutes, 5);
      expect(plan.isFullyScheduled, isTrue);
    });

    test('T8: Does not add a trailing unnecessary break', () {
      final plan = engine.generate(input([task()]));

      expect(plan.blocks.last.isStudyBlock, isTrue);
    });
  });

  group('Deadline and availability constraints', () {
    test('T9: Reports an overdue assignment', () {
      final plan = engine.generate(
        input([task(deadline: start.subtract(const Duration(hours: 1)))]),
      );

      expect(plan.blocks, isEmpty);
      expect(
        plan.unscheduledAssignments.single.reason,
        UnscheduledReason.deadlinePassed,
      );
    });

    test('T10: Never schedules study after the deadline', () {
      final due = start.add(const Duration(minutes: 30));

      final plan = engine.generate(input([task(minutes: 120, deadline: due)]));

      expect(plan.scheduledStudyMinutes, 30);
      expect(plan.unscheduledMinutes, 90);

      expect(
        studyBlocks(plan).every((block) => !block.end.isAfter(due)),
        isTrue,
      );
    });

    test('T11: Handles no available study time', () {
      final plan = engine.generate(input([task()], available: []));

      expect(plan.blocks, isEmpty);
      expect(plan.unscheduledMinutes, 60);
    });

    test('T12: Avoids occupied study sessions', () {
      final data = input(
        [task(minutes: 180)],
        available: [window(9, 13)],
        occupied: [window(10, 11)],
      );

      final plan = engine.generate(data);
      final metrics = evaluator.evaluate(data, plan);

      expect(metrics.occupiedTimeConflicts, 0);
      expect(metrics.isFeasible, isTrue);
    });

    test('T13: Handles fully occupied availability', () {
      final plan = engine.generate(
        input([task()], available: [window(9, 10)], occupied: [window(9, 10)]),
      );

      expect(plan.blocks, isEmpty);
    });

    test('T14: Clips availability to the planning horizon', () {
      final plan = engine.generate(input([task()], available: [window(7, 10)]));

      expect(plan.blocks.first.start, start);
    });

    test('T15: Merges overlapping availability windows', () {
      final windows = SchedulingEngine.mergeWindows([
        window(9, 12),
        window(10, 13),
      ]);

      expect(windows.length, 1);
      expect(windows.single.durationMinutes, 240);
    });

    test('T16: Merges adjacent availability windows', () {
      final windows = SchedulingEngine.mergeWindows([
        window(9, 10),
        window(10, 11),
      ]);

      expect(windows.length, 1);
      expect(windows.single.durationMinutes, 120);
    });

    test('T17: Subtracts an occupied middle period', () {
      final windows = SchedulingEngine.subtractWindows(
        [window(9, 13)],
        [window(10, 11)],
      );

      expect(windows.length, 2);
      expect(windows.first.durationMinutes, 60);
      expect(windows.last.durationMinutes, 120);
    });

    test('T18: Ignores occupied periods outside availability', () {
      final windows = SchedulingEngine.subtractWindows(
        [window(9, 12)],
        [window(13, 15)],
      );

      expect(windows.single.durationMinutes, 180);
    });
  });

  group('Daily workload and breaks', () {
    test('T19: Enforces the daily study limit', () {
      final plan = engine.generate(
        input([task(minutes: 180)], dailyLimit: 120),
      );

      expect(plan.scheduledStudyMinutes, 120);
      expect(plan.unscheduledMinutes, 60);
    });

    test('T20: Reports daily study limit exhaustion', () {
      final plan = engine.generate(
        input([task(minutes: 180)], dailyLimit: 120),
      );

      expect(
        plan.unscheduledAssignments.single.reason,
        UnscheduledReason.dailyLimitReached,
      );
    });

    test('T21: Resets daily study limits on the next day', () {
      final nextDay = DateTime(2026, 12, 15, 17);

      final plan = engine.generate(
        input(
          [task(minutes: 240, deadline: nextDay)],
          available: [window(9, 13), window(9, 13, day: 15)],
          planningEnd: nextDay,
          dailyLimit: 120,
        ),
      );

      expect(plan.scheduledStudyMinutes, 240);
      expect(plan.isFullyScheduled, isTrue);
    });

    test('T22: Splits availability crossing midnight', () {
      final windows = SchedulingEngine.splitByDay([
        StudyTimeWindow(
          start: DateTime(2026, 12, 14, 23),
          end: DateTime(2026, 12, 15, 1),
        ),
      ]);

      expect(windows.length, 2);
      expect(windows.first.durationMinutes, 60);
      expect(windows.last.durationMinutes, 60);
    });

    test('T23: Does not exceed preferred block duration', () {
      final plan = engine.generate(
        input([task(minutes: 120)], blockMinutes: 30),
      );

      expect(
        studyBlocks(plan).every((block) => block.durationMinutes <= 30),
        isTrue,
      );
    });

    test('T24: Breaks do not count toward study minutes', () {
      final plan = engine.generate(input([task(minutes: 120)]));

      expect(plan.scheduledStudyMinutes, 120);
      expect(plan.scheduledBreakMinutes, 10);
    });

    test('T25: Preserves recovery gaps across free windows', () {
      final data = input(
        [task(minutes: 120)],
        available: [window(9, 12)],
        occupied: [
          StudyTimeWindow(
            start: DateTime(2026, 12, 14, 10),
            end: DateTime(2026, 12, 14, 10, 5),
          ),
        ],
      );

      final plan = engine.generate(data);

      expect(evaluator.evaluate(data, plan).breakViolations, 0);
    });
  });

  group('Assignment dependencies', () {
    test('T26: Schedules prerequisites before dependent tasks', () {
      final plan = engine.generate(
        input([
          task(id: 'a', prerequisites: ['b']),
          task(id: 'b'),
        ]),
      );

      expect(studyBlocks(plan).first.assignmentId, 'b');
      expect(studyBlocks(plan).last.assignmentId, 'a');
    });

    test('T27: Supports completed prerequisites', () {
      final plan = engine.generate(
        input([
          task(id: 'a', prerequisites: ['b']),
          task(id: 'b', status: AssignmentStatus.completed),
        ]),
      );

      expect(studyBlocks(plan).single.assignmentId, 'a');
    });

    test('T28: Reports missing prerequisites', () {
      final plan = engine.generate(
        input([
          task(prerequisites: ['missing']),
        ]),
      );

      expect(
        plan.unscheduledAssignments.single.reason,
        UnscheduledReason.prerequisiteMissing,
      );
    });

    test('T29: Detects a direct dependency cycle', () {
      final plan = engine.generate(
        input([
          task(id: 'a', prerequisites: ['b']),
          task(id: 'b', prerequisites: ['a']),
        ]),
      );

      expect(plan.blocks, isEmpty);
      expect(plan.unscheduledAssignments.length, 2);

      expect(
        plan.unscheduledAssignments.every(
          (item) => item.reason == UnscheduledReason.circularDependency,
        ),
        isTrue,
      );
    });

    test('T30: Detects an indirect dependency cycle', () {
      final result = SchedulingEngine.findCircularDependencies([
        task(id: 'a', prerequisites: ['b']),
        task(id: 'b', prerequisites: ['c']),
        task(id: 'c', prerequisites: ['a']),
      ]);

      expect(result, {'a', 'b', 'c'});
    });

    test('T31: Schedules independent tasks despite cycles', () {
      final plan = engine.generate(
        input([
          task(id: 'a', prerequisites: ['b']),
          task(id: 'b', prerequisites: ['a']),
          task(id: 'c'),
        ]),
      );

      expect(studyBlocks(plan).single.assignmentId, 'c');
    });

    test('T32: Blocks tasks with unfinished prerequisites', () {
      final plan = engine.generate(
        input([
          task(id: 'a', prerequisites: ['b']),
          task(id: 'b', minutes: 180),
        ], dailyLimit: 120),
      );

      expect(
        plan.unscheduledAssignments
            .firstWhere((item) => item.assignmentId == 'a')
            .reason,
        UnscheduledReason.prerequisiteIncomplete,
      );
    });
  });

  group('Scheduling strategies', () {
    test('T33: Baseline prioritizes the earliest deadline', () {
      final plan = engine.generate(
        input([
          task(id: 'a'),
          task(id: 'b', deadline: start.add(const Duration(hours: 2))),
        ]),
        strategy: SchedulingStrategy.deadlineFirst,
      );

      expect(studyBlocks(plan).first.assignmentId, 'b');
    });

    test('T34: Intelligent planner considers difficulty', () {
      final plan = engine.generate(
        input([
          task(id: 'a', difficulty: AssignmentDifficulty.easy),
          task(id: 'b', difficulty: AssignmentDifficulty.hard),
        ]),
      );

      expect(studyBlocks(plan).first.assignmentId, 'b');
    });

    test('T35: Intelligent planner considers remaining workload', () {
      final windows = [window(9, 17)];

      final small = SchedulingEngine.priorityScore(
        task(minutes: 30),
        now: start,
        remainingMinutes: 30,
        freeWindows: windows,
      );

      final large = SchedulingEngine.priorityScore(
        task(minutes: 180),
        now: start,
        remainingMinutes: 180,
        freeWindows: windows,
      );

      expect(large, greaterThan(small));
    });

    test('T36: Generates deterministic study block ordering', () {
      final data = input([task(id: 'b'), task(id: 'a')]);

      final first = engine.generate(data);
      final second = engine.generate(data);

      expect(
        first.blocks.map((block) => block.assignmentId).toList(),
        second.blocks.map((block) => block.assignmentId).toList(),
      );

      expect(
        first.blocks.map((block) => block.start).toList(),
        second.blocks.map((block) => block.start).toList(),
      );
    });

    test('T37: Provides intelligent priority explanations', () {
      final plan = engine.generate(input([task()]));

      expect(plan.blocks.first.explanation, contains('Priority score'));
    });

    test('T38: Both strategies enforce prerequisites', () {
      final data = input([
        task(id: 'a', prerequisites: ['b']),
        task(id: 'b'),
      ]);

      for (final strategy in SchedulingStrategy.values) {
        final plan = engine.generate(data, strategy: strategy);

        expect(studyBlocks(plan).first.assignmentId, 'b');
        expect(evaluator.evaluate(data, plan).isFeasible, isTrue);
      }
    });

    test('T39: Reports invalid assignment durations', () {
      final plan = engine.generate(input([task(minutes: 5)]));

      expect(
        plan.unscheduledAssignments.single.reason,
        UnscheduledReason.invalidAssignment,
      );
    });

    test('T40: Both strategies produce conflict-free schedules', () {
      final data = input(
        [
          task(id: 'a', minutes: 90),
          task(id: 'b', minutes: 60),
          task(id: 'c', minutes: 45),
        ],
        occupied: [window(10, 11)],
      );

      for (final strategy in SchedulingStrategy.values) {
        final plan = engine.generate(data, strategy: strategy);

        final metrics = evaluator.evaluate(data, plan);

        expect(metrics.totalViolations, 0);
        expect(plan.hasOverlappingBlocks, isFalse);
        expect(
          plan.scheduledStudyMinutes + plan.unscheduledMinutes,
          plan.totalRequiredMinutes,
        );
      }
    });
  });
}
