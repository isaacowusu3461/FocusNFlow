import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/optimization_metrics.dart';
import 'package:focusnflow/models/optimization_result.dart';
import 'package:focusnflow/models/scheduling_input.dart';
import 'package:focusnflow/models/study_assignment.dart';
import 'package:focusnflow/models/study_plan.dart';

import 'package:focusnflow/services/graduate_optimization_engine.dart';
import 'package:focusnflow/services/scheduling_engine.dart';
import 'package:focusnflow/services/scheduling_evaluator.dart';

void main() {
  const engine = GraduateOptimizationEngine();
  const scheduler = SchedulingEngine();
  const evaluator = SchedulingEvaluator();

  final start = DateTime(2026, 12, 14, 8);
  final end = start.add(const Duration(days: 5));

  StudyAssignment assignment({
    String id = 'a1',
    int minutes = 120,
    DateTime? deadline,
    AssignmentDifficulty difficulty = AssignmentDifficulty.medium,
    AssignmentStatus status = AssignmentStatus.pending,
    List<String> prerequisites = const [],
  }) {
    return StudyAssignment(
      id: id,
      title: 'Assignment $id',
      courseCode: 'CSC 6370',
      deadline: deadline ?? end,
      estimatedMinutes: minutes,
      difficulty: difficulty,
      status: status,
      prerequisiteIds: prerequisites,
    );
  }

  StudyTimeWindow window({required DateTime time, int minutes = 240}) {
    return StudyTimeWindow(
      start: time,
      end: time.add(Duration(minutes: minutes)),
    );
  }

  SchedulingInput input({
    List<StudyAssignment>? assignments,
    List<StudyTimeWindow>? availability,
    List<StudyTimeWindow> occupied = const [],
    int dailyLimit = 240,
    int blockMinutes = 60,
    int minimumBlockMinutes = 15,
    int breakMinutes = 10,
  }) {
    return SchedulingInput(
      assignments:
          assignments ??
          [
            assignment(id: 'a1'),
            assignment(id: 'a2', difficulty: AssignmentDifficulty.hard),
          ],
      availableWindows:
          availability ??
          List.generate(
            5,
            (index) => window(time: start.add(Duration(days: index))),
          ),
      occupiedWindows: occupied,
      planningStart: start,
      planningEnd: end,
      maxStudyMinutesPerDay: dailyLimit,
      preferredBlockMinutes: blockMinutes,
      minimumBlockMinutes: minimumBlockMinutes,
      breakMinutes: breakMinutes,
    );
  }

  OptimizationCandidate candidate({
    String name = 'Test candidate',
    int scheduled = 120,
    int required = 240,
    int violations = 0,
    int completed = 1,
    double risk = 0.5,
    double imbalance = 30,
  }) {
    final plan = scheduler.generate(input());

    return OptimizationCandidate(
      name: name,
      description: 'Synthetic candidate for selection tests.',
      plan: plan,
      metrics: OptimizationMetrics(
        requiredMinutes: required,
        scheduledMinutes: scheduled,
        unscheduledMinutes: required - scheduled,
        totalAssignments: 2,
        fullyScheduledAssignments: completed,
        availableStudyDays: 5,
        activeStudyDays: 2,
        averageDailyMinutes: scheduled / 5,
        workloadImbalance: imbalance,
        difficultyWeightedImbalance: imbalance * 2,
        deadlineRisk: risk,
        peakDailyMinutes: scheduled,
        constraintViolations: violations,
        dailyStudyMinutes: const {},
        dailyWeightedMinutes: const {},
      ),
    );
  }

  List<String> signature(StudyPlan plan) {
    return plan.blocks.map((block) {
      return '${block.assignmentId}|'
          '${block.type.name}|'
          '${block.start.toIso8601String()}|'
          '${block.end.toIso8601String()}';
    }).toList();
  }

  group('Configuration generation', () {
    test('T1: Calculates balanced daily workload', () {
      final source = input(assignments: [assignment(minutes: 480)]);

      expect(
        GraduateOptimizationEngine.calculateBalancedDailyLimit(source),
        105,
      );
    });

    test('T2: Balanced target respects original daily limit', () {
      final source = input(assignments: [assignment(minutes: 2400)]);

      expect(
        GraduateOptimizationEngine.calculateBalancedDailyLimit(source),
        240,
      );
    });

    test('T3: Empty availability preserves daily limit', () {
      final source = input(availability: []);

      expect(
        GraduateOptimizationEngine.calculateBalancedDailyLimit(source),
        240,
      );
    });

    test('T4: Empty workload preserves daily limit', () {
      final source = input(assignments: []);

      expect(
        GraduateOptimizationEngine.calculateBalancedDailyLimit(source),
        240,
      );
    });

    test('T5: Daily options include original limit', () {
      expect(
        GraduateOptimizationEngine.dailyLimitOptions(input()),
        contains(240),
      );
    });

    test('T6: Daily options contain no duplicates', () {
      final values = GraduateOptimizationEngine.dailyLimitOptions(input());

      expect(values.length, values.toSet().length);
    });

    test('T7: Daily options respect allowed range', () {
      final source = input();

      final values = GraduateOptimizationEngine.dailyLimitOptions(source);

      expect(
        values.every(
          (value) =>
              value >= source.minimumBlockMinutes &&
              value <= source.maxStudyMinutesPerDay,
        ),
        isTrue,
      );
    });

    test('T8: Block options include preferred duration', () {
      expect(
        GraduateOptimizationEngine.blockDurationOptions(input(), 240),
        contains(60),
      );
    });

    test('T9: Block options respect reduced daily limit', () {
      final values = GraduateOptimizationEngine.blockDurationOptions(
        input(),
        30,
      );

      expect(values.every((value) => value >= 15 && value <= 30), isTrue);
    });

    test('T10: Block options contain no duplicates', () {
      final values = GraduateOptimizationEngine.blockDurationOptions(
        input(),
        240,
      );

      expect(values.length, values.toSet().length);
    });
  });

  group('Constraint preservation', () {
    test('T11: Variant preserves assignments', () {
      final source = input();

      final variant = GraduateOptimizationEngine.createVariant(
        source,
        dailyLimit: 120,
        blockMinutes: 30,
      );

      expect(variant.assignments, source.assignments);
    });

    test('T12: Variant preserves availability', () {
      final source = input();

      final variant = GraduateOptimizationEngine.createVariant(
        source,
        dailyLimit: 120,
        blockMinutes: 30,
      );

      expect(variant.availableWindows, source.availableWindows);
    });

    test('T13: Variant preserves occupied windows', () {
      final source = input(occupied: [window(time: start, minutes: 60)]);

      final variant = GraduateOptimizationEngine.createVariant(
        source,
        dailyLimit: 120,
        blockMinutes: 30,
      );

      expect(variant.occupiedWindows, source.occupiedWindows);
    });

    test('T14: Variant preserves planning horizon', () {
      final source = input();

      final variant = GraduateOptimizationEngine.createVariant(
        source,
        dailyLimit: 120,
        blockMinutes: 30,
      );

      expect(variant.planningStart, source.planningStart);
      expect(variant.planningEnd, source.planningEnd);
    });

    test('T15: Variant preserves recovery break duration', () {
      final source = input(breakMinutes: 20);

      final variant = GraduateOptimizationEngine.createVariant(
        source,
        dailyLimit: 120,
        blockMinutes: 30,
      );

      expect(variant.breakMinutes, 20);
    });

    test('T16: Variant preserves minimum block duration', () {
      final source = input(minimumBlockMinutes: 20);

      final variant = GraduateOptimizationEngine.createVariant(
        source,
        dailyLimit: 120,
        blockMinutes: 30,
      );

      expect(variant.minimumBlockMinutes, 20);
    });

    test('T17: Rejects increased daily study limit', () {
      expect(
        () => GraduateOptimizationEngine.createVariant(
          input(),
          dailyLimit: 300,
          blockMinutes: 60,
        ),
        throwsArgumentError,
      );
    });

    test('T18: Rejects invalid block duration', () {
      expect(
        () => GraduateOptimizationEngine.createVariant(
          input(),
          dailyLimit: 30,
          blockMinutes: 60,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Candidate selection', () {
    test('T19: Rejects infeasible candidates', () {
      final feasible = candidate(name: 'Feasible');

      final infeasible = candidate(
        name: 'Infeasible',
        scheduled: 240,
        completed: 2,
        violations: 1,
      );

      final selected = GraduateOptimizationEngine.selectBest([
        infeasible,
        feasible,
      ]);

      expect(selected.name, 'Feasible');
    });

    test('T20: Prefers greater workload completion', () {
      final partial = candidate(scheduled: 120);

      final complete = candidate(scheduled: 240, completed: 2);

      expect(
        GraduateOptimizationEngine.selectBest([partial, complete]),
        same(complete),
      );
    });

    test('T21: Prefers more fully scheduled assignments', () {
      final first = candidate(completed: 0);
      final second = candidate(completed: 1);

      expect(
        GraduateOptimizationEngine.selectBest([first, second]),
        same(second),
      );
    });

    test('T22: Prefers lower deadline risk', () {
      final first = candidate(risk: 0.8);
      final second = candidate(risk: 0.2);

      expect(
        GraduateOptimizationEngine.selectBest([first, second]),
        same(second),
      );
    });

    test('T23: Prefers lower workload imbalance', () {
      final first = candidate(imbalance: 90);
      final second = candidate(imbalance: 20);

      expect(
        GraduateOptimizationEngine.selectBest([first, second]),
        same(second),
      );
    });

    test('T24: Equal candidates preserve deterministic order', () {
      final first = candidate(name: 'First');
      final second = candidate(name: 'Second');

      expect(
        GraduateOptimizationEngine.selectBest([first, second]),
        same(first),
      );
    });

    test('T25: Rejects an empty candidate list', () {
      expect(
        () => GraduateOptimizationEngine.selectBest([]),
        throwsA(isA<OptimizationException>()),
      );
    });

    test('T26: Rejects an entirely infeasible candidate set', () {
      expect(
        () => GraduateOptimizationEngine.selectBest([
          candidate(violations: 1),
          candidate(violations: 2),
        ]),
        throwsA(isA<OptimizationException>()),
      );
    });
  });

  group('Graduate optimization engine', () {
    test('T27: Generates original baseline candidate', () {
      final result = engine.optimize(input());

      expect(result.baseline.plan.strategy, SchedulingStrategy.deadlineFirst);
    });

    test('T28: Generates original intelligent candidate', () {
      final result = engine.optimize(input());

      expect(result.intelligent.plan.strategy, SchedulingStrategy.intelligent);
    });

    test('T29: Generates alternative candidates', () {
      final result = engine.optimize(input());

      expect(result.evaluatedCandidates, greaterThan(2));
    });

    test('T30: Respects maximum candidate budget', () {
      final result = engine.optimize(input());

      expect(
        result.evaluatedCandidates,
        lessThanOrEqualTo(GraduateOptimizationEngine.maximumCandidates),
      );
    });

    test('T31: Selected schedule is feasible', () {
      final source = input();
      final result = engine.optimize(source);

      final validation = evaluator.evaluate(source, result.optimizedPlan);

      expect(result.isFeasible, isTrue);
      expect(validation.totalViolations, 0);
    });

    test('T32: Selected result is not worse than baseline', () {
      final result = engine.optimize(input());

      expect(
        OptimizationMetrics.compare(
          result.optimizedMetrics,
          result.baseline.metrics,
        ),
        lessThanOrEqualTo(0),
      );
    });

    test('T33: Selected result is not worse than intelligent', () {
      final result = engine.optimize(input());

      expect(
        OptimizationMetrics.compare(
          result.optimizedMetrics,
          result.intelligent.metrics,
        ),
        lessThanOrEqualTo(0),
      );
    });

    test('T34: Handles empty workload safely', () {
      final result = engine.optimize(input(assignments: []));

      expect(result.optimizedPlan.blocks, isEmpty);
      expect(result.optimizedMetrics.requiredMinutes, 0);
      expect(result.optimizedMetrics.unscheduledMinutes, 0);
      expect(result.evaluatedCandidates, 2);
      expect(result.isFeasible, isTrue);
    });

    test('T35: Handles unavailable study time safely', () {
      final result = engine.optimize(input(availability: []));

      expect(result.optimizedPlan.blocks, isEmpty);
      expect(result.optimizedMetrics.scheduledMinutes, 0);
      expect(result.optimizedMetrics.unscheduledMinutes, 240);
      expect(result.isFeasible, isTrue);
    });

    test('T36: Handles insufficient availability', () {
      final source = input(
        assignments: [assignment(minutes: 480)],
        availability: [window(time: start, minutes: 60)],
      );

      final result = engine.optimize(source);

      expect(result.optimizedMetrics.unscheduledMinutes, greaterThan(0));

      expect(result.isFeasible, isTrue);
    });

    test('T37: Preserves prerequisite constraints', () {
      final source = input(
        assignments: [
          assignment(id: 'a1', minutes: 60),
          assignment(id: 'a2', minutes: 60, prerequisites: ['a1']),
        ],
      );

      final result = engine.optimize(source);

      final validation = evaluator.evaluate(source, result.optimizedPlan);

      expect(validation.totalViolations, 0);
      expect(result.optimizedMetrics.fullyScheduledAssignments, 2);
    });

    test('T38: Avoids occupied time windows', () {
      final occupied = window(time: start, minutes: 120);

      final source = input(occupied: [occupied]);

      final result = engine.optimize(source);

      for (final block in result.optimizedPlan.blocks) {
        final blockWindow = StudyTimeWindow(start: block.start, end: block.end);

        expect(blockWindow.overlaps(occupied), isFalse);
      }

      expect(result.isFeasible, isTrue);
    });

    test('T39: Produces deterministic scheduling decisions', () {
      final source = input();

      final first = engine.optimize(source);
      final second = engine.optimize(source);

      expect(first.selected.name, second.selected.name);

      expect(signature(first.optimizedPlan), signature(second.optimizedPlan));

      expect(first.optimizedMetrics.toJson(), second.optimizedMetrics.toJson());
    });

    test('T40: Exports complete optimization results', () {
      final result = engine.optimize(input());

      final data = result.toJson();

      expect(data['baseline'], isA<Map>());
      expect(data['intelligent'], isA<Map>());
      expect(data['selected'], isA<Map>());
      expect(data['candidates'], isA<List>());
      expect(data['explanations'], isNotEmpty);
      expect(data['isFeasible'], isTrue);

      expect(
        result.feasibleCandidates + result.rejectedCandidates,
        result.evaluatedCandidates,
      );

      expect(result.executionMicroseconds, greaterThanOrEqualTo(0));
    });
  });
}
