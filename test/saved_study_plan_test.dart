import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/saved_study_plan.dart';
import 'package:focusnflow/models/study_plan.dart';
import 'package:focusnflow/services/study_plan_service.dart';

void main() {
  final now = DateTime(2026, 12, 14, 8);

  StudyBlock block({
    DateTime? start,
    int minutes = 60,
    String id = 'assignment-1',
    String explanation = 'Scheduled before the deadline.',
  }) {
    final blockStart = start ?? now.add(const Duration(hours: 1));

    return StudyBlock(
      assignmentId: id,
      title: 'React Project',
      courseCode: 'CSC 6370',
      start: blockStart,
      end: blockStart.add(Duration(minutes: minutes)),
      type: StudyBlockType.study,
      explanation: explanation,
    );
  }

  UnscheduledAssignment remaining({int minutes = 60}) {
    return UnscheduledAssignment(
      assignmentId: 'assignment-1',
      title: 'React Project',
      remainingMinutes: minutes,
      reason: UnscheduledReason.insufficientAvailability,
      explanation: 'Additional study time is required.',
    );
  }

  StudyPlan plan({
    List<StudyBlock>? blocks,
    List<UnscheduledAssignment> unscheduled = const [],
    int requiredMinutes = 60,
    int totalAssignments = 1,
    int fullyScheduled = 1,
    SchedulingStrategy strategy = SchedulingStrategy.intelligent,
    DateTime? planningEnd,
  }) {
    return StudyPlan(
      id: 'plan-1',
      strategy: strategy,
      generatedAt: now,
      planningStart: now,
      planningEnd: planningEnd ?? now.add(const Duration(days: 7)),
      blocks: blocks ?? [block()],
      unscheduledAssignments: unscheduled,
      totalRequiredMinutes: requiredMinutes,
      totalAssignments: totalAssignments,
      fullyScheduledAssignments: fullyScheduled,
    );
  }

  SavedStudyPlan saved({StudyPlan? value}) {
    return SavedStudyPlan(id: 'saved-1', plan: value ?? plan(), createdAt: now);
  }

  group('Study plan serialization', () {
    test('T1: Stores the supported schema version', () {
      expect(saved().toMap()['schemaVersion'], 1);
    });

    test('T2: Serializes the intelligent strategy', () {
      expect(saved().toMap()['strategy'], 'intelligent');
    });

    test('T3: Serializes the baseline strategy', () {
      final value = saved(
        value: plan(strategy: SchedulingStrategy.deadlineFirst),
      );

      expect(value.toMap()['strategy'], 'deadlineFirst');
    });

    test('T4: Stores timestamps correctly', () {
      final data = saved().toMap();

      expect(data['generatedAt'], isA<Timestamp>());
      expect(data['planningStart'], isA<Timestamp>());
      expect(data['planningEnd'], isA<Timestamp>());
      expect(data['createdAt'], isA<Timestamp>());
    });

    test('T5: Uses a server timestamp for new plans', () {
      final value = SavedStudyPlan(id: 'new-plan', plan: plan());

      expect(value.toMap()['createdAt'], isA<FieldValue>());
    });

    test('T6: Serializes study block information', () {
      final data = SavedStudyPlan.blockToMap(block());

      expect(data['assignmentId'], 'assignment-1');
      expect(data['courseCode'], 'CSC 6370');
      expect(data['type'], 'study');
    });

    test('T7: Restores a study block', () {
      final restored = SavedStudyPlan.blockFromMap(
        SavedStudyPlan.blockToMap(block()),
      );

      expect(restored.durationMinutes, 60);
      expect(restored.title, 'React Project');
    });

    test('T8: Preserves scheduling explanations', () {
      final restored = SavedStudyPlan.blockFromMap(
        SavedStudyPlan.blockToMap(block()),
      );

      expect(restored.explanation, 'Scheduled before the deadline.');
    });

    test('T9: Serializes unscheduled assignments', () {
      final data = SavedStudyPlan.unscheduledToMap(remaining());

      expect(data['remainingMinutes'], 60);
      expect(data['reason'], 'insufficientAvailability');
    });

    test('T10: Restores unscheduled assignments', () {
      final restored = SavedStudyPlan.unscheduledFromMap(
        SavedStudyPlan.unscheduledToMap(remaining()),
      );

      expect(restored.remainingMinutes, 60);
      expect(restored.reason, UnscheduledReason.insufficientAvailability);
    });

    test('T11: Restores a complete saved plan', () {
      final restored = SavedStudyPlan.fromMap('restored-1', saved().toMap());

      expect(restored.id, 'restored-1');
      expect(restored.plan.scheduledStudyMinutes, 60);
      expect(restored.plan.isFullyScheduled, isTrue);
    });

    test('T12: Restores a partial saved plan', () {
      final value = saved(
        value: plan(
          requiredMinutes: 120,
          fullyScheduled: 0,
          unscheduled: [remaining()],
        ),
      );

      final restored = SavedStudyPlan.fromMap('partial', value.toMap());

      expect(restored.plan.unscheduledMinutes, 60);
      expect(restored.plan.isFullyScheduled, isFalse);
    });

    test('T13: Rejects unsupported schema versions', () {
      final data = saved().toMap();
      data['schemaVersion'] = 99;

      expect(
        () => SavedStudyPlan.fromMap('invalid', data),
        throwsFormatException,
      );
    });
  });

  group('Study plan validation', () {
    test('T14: Accepts a valid complete schedule', () {
      expect(SavedStudyPlan.isValidPlan(plan()), isTrue);
    });

    test('T15: Accepts a valid partial schedule', () {
      expect(
        SavedStudyPlan.isValidPlan(
          plan(
            requiredMinutes: 120,
            fullyScheduled: 0,
            unscheduled: [remaining()],
          ),
        ),
        isTrue,
      );
    });

    test('T16: Rejects overlapping study blocks', () {
      expect(
        SavedStudyPlan.isValidPlan(
          plan(blocks: [block(), block()], requiredMinutes: 120),
        ),
        isFalse,
      );
    });

    test('T17: Rejects inconsistent workload totals', () {
      expect(SavedStudyPlan.isValidPlan(plan(requiredMinutes: 120)), isFalse);
    });

    test('T18: Rejects blocks outside the planning period', () {
      expect(
        SavedStudyPlan.isValidPlan(
          plan(blocks: [block(start: now.subtract(const Duration(hours: 2)))]),
        ),
        isFalse,
      );
    });

    test('T19: Rejects oversized explanations', () {
      expect(
        SavedStudyPlan.isValidPlan(
          plan(blocks: [block(explanation: List.filled(501, 'a').join())]),
        ),
        isFalse,
      );
    });

    test('T20: Rejects excessive planning periods', () {
      expect(
        SavedStudyPlan.isValidPlan(
          plan(planningEnd: now.add(const Duration(days: 31))),
        ),
        isFalse,
      );
    });

    test('T21: Rejects inconsistent assignment counts', () {
      expect(SavedStudyPlan.isValidPlan(plan(totalAssignments: 2)), isFalse);
    });

    test('T22: Rejects duplicate unscheduled assignments', () {
      expect(
        SavedStudyPlan.isValidPlan(
          plan(
            totalAssignments: 2,
            fullyScheduled: 0,
            requiredMinutes: 180,
            unscheduled: [remaining(), remaining()],
          ),
        ),
        isFalse,
      );
    });

    test('T23: Rejects zero remaining workload', () {
      expect(
        SavedStudyPlan.isValidPlan(
          plan(fullyScheduled: 0, unscheduled: [remaining(minutes: 0)]),
        ),
        isFalse,
      );
    });

    test('T24: Rejects invalid data during serialization', () {
      expect(
        () => saved(value: plan(requiredMinutes: 120)).toMap(),
        throwsFormatException,
      );
    });
  });

  group('History and service utilities', () {
    test('T25: Identifies expired planning periods', () {
      expect(saved().isExpiredAt(now.add(const Duration(days: 8))), isTrue);
    });

    test('T26: Identifies current planning periods', () {
      expect(saved().isExpiredAt(now), isFalse);
    });

    test('T27: Sorts saved plans newest first', () {
      final older = SavedStudyPlan(id: 'older', plan: plan(), createdAt: now);

      final newer = SavedStudyPlan(
        id: 'newer',
        plan: plan(),
        createdAt: now.add(const Duration(hours: 1)),
      );

      final items = [older, newer]..sort(SavedStudyPlan.compare);

      expect(items.first.id, 'newer');
    });

    test('T28: Accepts valid document identifiers', () {
      expect(StudyPlanService.isValidDocumentId('plan-123'), isTrue);
    });

    test('T29: Rejects invalid document identifiers', () {
      for (final id in ['', '.', '..', 'a/b', ' plan']) {
        expect(StudyPlanService.isValidDocumentId(id), isFalse);
      }
    });

    test('T30: Returns readable service errors', () {
      expect(
        StudyPlanService.errorMessage(
          const StudyPlanException('Invalid study plan.'),
        ),
        'Invalid study plan.',
      );
    });
  });
}
