import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/models/scheduling_input.dart';
import 'package:focusnflow/models/study_assignment.dart';
import 'package:focusnflow/models/study_plan.dart';
import 'package:focusnflow/services/scheduling_engine.dart';
import 'package:focusnflow/services/scheduling_evaluator.dart';

void main() {
  const evaluator = SchedulingEvaluator();
  const engine = SchedulingEngine();

  final start = DateTime(2026, 12, 14, 9);
  final end = DateTime(2026, 12, 14, 17);

  StudyAssignment assignment({
    String id = 'a',
    int minutes = 120,
    DateTime? deadline,
    List<String> prerequisites = const [],
  }) {
    return StudyAssignment(
      id: id,
      title: 'Assignment $id',
      courseCode: 'CSC 6370',
      deadline: deadline ?? end,
      estimatedMinutes: minutes,
      prerequisiteIds: prerequisites,
    );
  }

  SchedulingInput input({
    List<StudyAssignment>? assignments,
    List<StudyTimeWindow> occupied = const [],
    int dailyLimit = 240,
    int breakMinutes = 10,
  }) {
    return SchedulingInput(
      assignments: assignments ?? [assignment()],
      availableWindows: [StudyTimeWindow(start: start, end: end)],
      occupiedWindows: occupied,
      planningStart: start,
      planningEnd: end,
      maxStudyMinutesPerDay: dailyLimit,
      breakMinutes: breakMinutes,
    );
  }

  StudyBlock block(int startHour, int endHour, {String id = 'a'}) {
    return StudyBlock(
      assignmentId: id,
      title: 'Assignment $id',
      courseCode: 'CSC 6370',
      start: DateTime(2026, 12, 14, startHour),
      end: DateTime(2026, 12, 14, endHour),
      type: StudyBlockType.study,
    );
  }

  StudyPlan plan(List<StudyBlock> blocks) {
    return StudyPlan(
      id: 'test-plan',
      strategy: SchedulingStrategy.intelligent,
      generatedAt: start,
      planningStart: start,
      planningEnd: end,
      blocks: blocks,
      unscheduledAssignments: [],
      totalRequiredMinutes: 120,
      totalAssignments: 1,
      fullyScheduledAssignments: 0,
    );
  }

  test('T1: Evaluates a valid complete schedule', () {
    final data = input();
    final result = evaluator.evaluate(data, engine.generate(data));

    expect(result.isFeasible, isTrue);
    expect(result.isComplete, isTrue);
    expect(result.totalViolations, 0);
  });

  test('T2: Calculates required study minutes', () {
    final data = input();

    final result = evaluator.evaluate(data, engine.generate(data));

    expect(result.requiredMinutes, 120);
  });

  test('T3: Calculates scheduled workload percentage', () {
    final result = evaluator.evaluate(input(), plan([block(9, 10)]));

    expect(result.workloadPercentage, 50);
  });

  test('T4: Calculates unscheduled study minutes', () {
    final result = evaluator.evaluate(input(), plan([block(9, 10)]));

    expect(result.unscheduledMinutes, 60);
  });

  test('T5: Calculates assignment completion percentage', () {
    final data = input(
      assignments: [
        assignment(id: 'a', minutes: 60),
        assignment(id: 'b', minutes: 60),
      ],
    );

    final result = evaluator.evaluate(data, plan([block(9, 10)]));

    expect(result.completionPercentage, 50);
  });

  test('T6: Detects deadline violations', () {
    final result = evaluator.evaluate(
      input(assignments: [assignment(deadline: DateTime(2026, 12, 14, 10))]),
      plan([block(10, 11)]),
    );

    expect(result.deadlineViolations, 1);
  });

  test('T7: Detects overlapping study blocks', () {
    final result = evaluator.evaluate(
      input(),
      plan([block(9, 10), block(9, 10)]),
    );

    expect(result.overlappingBlocks, 1);
  });

  test('T8: Detects availability violations', () {
    final result = evaluator.evaluate(input(), plan([block(8, 9)]));

    expect(result.availabilityViolations, 1);
  });

  test('T9: Detects occupied-time conflicts', () {
    final result = evaluator.evaluate(
      input(
        occupied: [
          StudyTimeWindow(
            start: DateTime(2026, 12, 14, 10),
            end: DateTime(2026, 12, 14, 11),
          ),
        ],
      ),
      plan([block(10, 11)]),
    );

    expect(result.occupiedTimeConflicts, 1);
  });

  test('T10: Detects daily study limit violations', () {
    final result = evaluator.evaluate(
      input(dailyLimit: 60),
      plan([block(9, 10), block(11, 12)]),
    );

    expect(result.dailyLimitViolations, 1);
  });

  test('T11: Detects missing recovery time', () {
    final result = evaluator.evaluate(
      input(),
      plan([block(9, 10), block(10, 11)]),
    );

    expect(result.breakViolations, 1);
  });

  test('T12: Accepts zero-minute break configuration', () {
    final result = evaluator.evaluate(
      input(breakMinutes: 0),
      plan([block(9, 10), block(10, 11)]),
    );

    expect(result.breakViolations, 0);
  });

  test('T13: Detects prerequisite ordering violations', () {
    final result = evaluator.evaluate(
      input(
        assignments: [
          assignment(id: 'a', minutes: 60, prerequisites: ['b']),
          assignment(id: 'b', minutes: 60),
        ],
      ),
      plan([block(9, 10, id: 'a'), block(11, 12, id: 'b')]),
    );

    expect(result.prerequisiteViolations, 1);
  });

  test('T14: Accepts correct prerequisite ordering', () {
    final result = evaluator.evaluate(
      input(
        assignments: [
          assignment(id: 'a', minutes: 60, prerequisites: ['b']),
          assignment(id: 'b', minutes: 60),
        ],
      ),
      plan([block(9, 10, id: 'b'), block(11, 12, id: 'a')]),
    );

    expect(result.prerequisiteViolations, 0);
  });

  test('T15: Detects excessive assignment allocation', () {
    final result = evaluator.evaluate(
      input(assignments: [assignment(minutes: 60)]),
      plan([block(9, 10), block(11, 12)]),
    );

    expect(result.workloadViolations, 1);
  });

  test('T16: Detects unknown assignment identifiers', () {
    final result = evaluator.evaluate(
      input(),
      plan([block(9, 10, id: 'missing')]),
    );

    expect(result.invalidBlockViolations, 1);
  });

  test('T17: Balanced daily workload has zero imbalance', () {
    expect(SchedulingEvaluator.calculateImbalance([60, 60, 60]), 0);
  });

  test('T18: Calculates uneven daily workload imbalance', () {
    expect(SchedulingEvaluator.calculateImbalance([0, 120]), 60);
  });

  test('T19: Handles an empty workload', () {
    final data = input(assignments: []);

    final result = evaluator.evaluate(data, engine.generate(data));

    expect(result.completionPercentage, 100);
    expect(result.workloadPercentage, 100);
    expect(result.isComplete, isTrue);
  });

  test('T20: Exports evaluation metrics', () {
    final data = input();

    final result = evaluator.evaluate(data, engine.generate(data)).toMap();

    expect(result['isFeasible'], isTrue);
    expect(result['scheduledMinutes'], 120);
    expect(result['totalViolations'], 0);
    expect(result['dailyStudyMinutes'], isA<Map>());
  });
}
