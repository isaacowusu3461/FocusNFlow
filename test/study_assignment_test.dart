
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/models/study_assignment.dart';
import 'package:focusnflow/models/scheduling_input.dart';
import 'package:focusnflow/models/study_plan.dart';

void main() {
  final now = DateTime(2026, 12, 13, 9);
  final deadline = now.add(const Duration(days: 2));

  StudyAssignment assignment({
    String id = 'assignment-1',
    DateTime? due,
    int minutes = 90,
    AssignmentDifficulty difficulty =
        AssignmentDifficulty.medium,
    AssignmentStatus status = AssignmentStatus.pending,
  }) {
    return StudyAssignment(
      id: id,
      title: 'React Assignment',
      courseCode: 'CSC 6370',
      deadline: due ?? deadline,
      estimatedMinutes: minutes,
      difficulty: difficulty,
      status: status,
    );
  }

  StudyTimeWindow window(int startHour, int endHour) {
    return StudyTimeWindow(
      start: DateTime(2026, 12, 13, startHour),
      end: DateTime(2026, 12, 13, endHour),
    );
  }

  StudyBlock block(int startHour, int endHour) {
    return StudyBlock(
      assignmentId: 'assignment-1',
      title: 'React Assignment',
      courseCode: 'CSC 6370',
      start: DateTime(2026, 12, 13, startHour),
      end: DateTime(2026, 12, 13, endHour),
      type: StudyBlockType.study,
    );
  }

  group('StudyAssignment', () {
    test('T1: Creates a pending assignment', () {
      expect(assignment().isCompleted, isFalse);
      expect(assignment().statusLabel, 'Pending');
    });

    test('T2: Identifies a completed assignment', () {
      final item = assignment(
        status: AssignmentStatus.completed,
      );

      expect(item.isCompleted, isTrue);
      expect(item.statusLabel, 'Completed');
    });

    test('T3: Detects an overdue assignment', () {
      final item = assignment(
        due: now.subtract(const Duration(hours: 1)),
      );

      expect(item.isOverdueAt(now), isTrue);
    });

    test('T4: Future assignment is not overdue', () {
      expect(assignment().isOverdueAt(now), isFalse);
    });

    test('T5: Completed assignment is not overdue', () {
      final item = assignment(
        due: now.subtract(const Duration(days: 1)),
        status: AssignmentStatus.completed,
      );

      expect(item.isOverdueAt(now), isFalse);
    });

    test('T6: Detects an upcoming deadline', () {
      expect(
        assignment().isDueWithin(
          now,
          const Duration(days: 3),
        ),
        isTrue,
      );
    });

    test('T7: Rejects deadlines outside the period', () {
      expect(
        assignment().isDueWithin(
          now,
          const Duration(hours: 12),
        ),
        isFalse,
      );
    });

    test('T8: Returns difficulty weights', () {
      expect(
        assignment(
          difficulty: AssignmentDifficulty.easy,
        ).difficultyWeight,
        1,
      );

      expect(assignment().difficultyWeight, 2);

      expect(
        assignment(
          difficulty: AssignmentDifficulty.hard,
        ).difficultyWeight,
        3,
      );
    });

    test('T9: Returns difficulty labels', () {
      expect(
        assignment(
          difficulty: AssignmentDifficulty.easy,
        ).difficultyLabel,
        'Easy',
      );

      expect(assignment().difficultyLabel, 'Medium');

      expect(
        assignment(
          difficulty: AssignmentDifficulty.hard,
        ).difficultyLabel,
        'Hard',
      );
    });

    test('T10: Formats study duration', () {
      expect(assignment(minutes: 30).formattedDuration,
          '30 min');

      expect(assignment(minutes: 60).formattedDuration,
          '1h');

      expect(assignment(minutes: 90).formattedDuration,
          '1h 30m');
    });

    test('T11: Validates assignment titles', () {
      expect(
        StudyAssignment.isValidTitle('React Project'),
        isTrue,
      );

      expect(
        StudyAssignment.isValidTitle('  '),
        isFalse,
      );

      expect(
        StudyAssignment.isValidTitle('AB'),
        isFalse,
      );
    });

    test('T12: Validates description length', () {
      expect(
        StudyAssignment.isValidDescription(''),
        isTrue,
      );

      expect(
        StudyAssignment.isValidDescription(
          List.filled(1001, 'a').join(),
        ),
        isFalse,
      );
    });

    test('T13: Validates course codes', () {
      expect(
        StudyAssignment.isValidCourseCode('CSC 6370'),
        isTrue,
      );

      expect(
        StudyAssignment.isValidCourseCode('Invalid'),
        isFalse,
      );
    });

    test('T14: Validates estimated duration boundaries', () {
      expect(StudyAssignment.isValidDuration(15), isTrue);
      expect(StudyAssignment.isValidDuration(2400), isTrue);
      expect(StudyAssignment.isValidDuration(14), isFalse);
      expect(StudyAssignment.isValidDuration(2401), isFalse);
    });

    test('T15: Validates future deadlines', () {
      expect(
        StudyAssignment.isValidDeadline(deadline, now),
        isTrue,
      );

      expect(
        StudyAssignment.isValidDeadline(now, now),
        isFalse,
      );
    });

    test('T16: Accepts valid prerequisites', () {
      expect(
        StudyAssignment.isValidPrerequisites(
          'a',
          ['b', 'c'],
        ),
        isTrue,
      );
    });

    test('T17: Rejects self dependencies', () {
      expect(
        StudyAssignment.isValidPrerequisites('a', ['a']),
        isFalse,
      );
    });

    test('T18: Rejects duplicate prerequisites', () {
      expect(
        StudyAssignment.isValidPrerequisites(
          'a',
          ['b', 'b'],
        ),
        isFalse,
      );
    });

    test('T19: Rejects invalid prerequisite identifiers', () {
      for (final id in ['', '.', '..', 'a/b', ' b ']) {
        expect(
          StudyAssignment.isValidPrerequisites('a', [id]),
          isFalse,
        );
      }
    });

    test('T20: Converts assignment from Firestore data', () {
      final item = StudyAssignment.fromMap(
        'a',
        {
          'title': 'React Assignment',
          'description': 'Complete React components',
          'courseCode': 'CSC 6370',
          'deadline': Timestamp.fromDate(deadline),
          'estimatedMinutes': 90,
          'difficulty': 'hard',
          'status': 'pending',
          'prerequisiteIds': ['b'],
        },
      );

      expect(item.id, 'a');
      expect(item.deadline, deadline);
      expect(item.difficulty, AssignmentDifficulty.hard);
      expect(item.prerequisiteIds, ['b']);
    });

    test('T21: Converts assignment to Firestore data', () {
      final data = assignment().toMap();

      expect(data['title'], 'React Assignment');
      expect(data['difficulty'], 'medium');
      expect(data['status'], 'pending');
      expect(data['deadline'], isA<Timestamp>());
      expect(data['updatedAt'], isA<FieldValue>());
    });

    test('T22: Sorts assignments by deadline', () {
      final items = [
        assignment(id: 'b'),
        assignment(
          id: 'a',
          due: now.add(const Duration(hours: 2)),
        ),
      ];

      items.sort(StudyAssignment.compareByDeadline);

      expect(items.first.id, 'a');
    });

    test('T23: Uses identifier to break deadline ties', () {
      final items = [
        assignment(id: 'b'),
        assignment(id: 'a'),
      ];

      items.sort(StudyAssignment.compareByDeadline);

      expect(items.first.id, 'a');
    });

    test('T24: Copies assignment without changing original', () {
      final original = assignment();

      final updated = original.copyWith(
        estimatedMinutes: 120,
        status: AssignmentStatus.completed,
      );

      expect(updated.id, original.id);
      expect(updated.estimatedMinutes, 120);
      expect(updated.isCompleted, isTrue);
      expect(original.estimatedMinutes, 90);
      expect(original.isCompleted, isFalse);
    });
  });

  group('SchedulingInput', () {
    test('T25: Calculates time window duration', () {
      expect(window(9, 11).durationMinutes, 120);
    });

    test('T26: Rejects invalid time windows', () {
      expect(() => window(11, 9), throwsArgumentError);
      expect(() => window(9, 9), throwsArgumentError);
    });

    test('T27: Detects overlapping time windows', () {
      expect(
        window(9, 11).overlaps(window(10, 12)),
        isTrue,
      );
    });

    test('T28: Adjacent time windows do not overlap', () {
      expect(
        window(9, 10).overlaps(window(10, 11)),
        isFalse,
      );
    });

    test('T29: Calculates window intersection', () {
      final result = window(9, 11).intersection(
        window(10, 12),
      );

      expect(result?.durationMinutes, 60);
    });

    test('T30: Non-overlapping windows have no intersection',
        () {
      expect(
        window(9, 10).intersection(window(11, 12)),
        isNull,
      );
    });

    test('T31: Validates time window containment', () {
      expect(
        window(9, 12).containsWindow(window(10, 11)),
        isTrue,
      );

      expect(
        window(9, 12).containsWindow(window(11, 13)),
        isFalse,
      );
    });

    test('T32: Calculates pending assignment workload', () {
      final input = SchedulingInput(
        assignments: [
          assignment(id: 'a', minutes: 90),
          assignment(
            id: 'b',
            minutes: 120,
            status: AssignmentStatus.completed,
          ),
        ],
        availableWindows: [window(9, 12)],
        planningStart: now,
        planningEnd: deadline,
      );

      expect(input.pendingAssignments.length, 1);
      expect(input.totalRequiredMinutes, 90);
    });

    test('T33: Rejects invalid planning periods', () {
      expect(
        () => SchedulingInput(
          assignments: [],
          availableWindows: [],
          planningStart: deadline,
          planningEnd: now,
        ),
        throwsArgumentError,
      );
    });

    test('T34: Rejects invalid daily study limits', () {
      expect(
        () => SchedulingInput(
          assignments: [],
          availableWindows: [],
          planningStart: now,
          planningEnd: deadline,
          maxStudyMinutesPerDay: 0,
        ),
        throwsArgumentError,
      );
    });

    test('T35: Rejects invalid block durations', () {
      expect(
        () => SchedulingInput(
          assignments: [],
          availableWindows: [],
          planningStart: now,
          planningEnd: deadline,
          minimumBlockMinutes: 30,
          preferredBlockMinutes: 15,
        ),
        throwsArgumentError,
      );
    });

    test('T36: Rejects duplicate assignment identifiers', () {
      expect(
        () => SchedulingInput(
          assignments: [assignment(), assignment()],
          availableWindows: [],
          planningStart: now,
          planningEnd: deadline,
        ),
        throwsArgumentError,
      );
    });
  });

  group('StudyPlan', () {
    StudyPlan plan({
      List<StudyBlock>? blocks,
      int requiredMinutes = 120,
      int completedAssignments = 1,
      List<UnscheduledAssignment> unscheduled = const [],
    }) {
      return StudyPlan(
        id: 'plan-1',
        strategy: SchedulingStrategy.intelligent,
        generatedAt: now,
        planningStart: now,
        planningEnd: deadline,
        blocks: blocks ?? [block(9, 10), block(11, 12)],
        unscheduledAssignments: unscheduled,
        totalRequiredMinutes: requiredMinutes,
        totalAssignments: 1,
        fullyScheduledAssignments: completedAssignments,
      );
    }

    test('T37: Calculates scheduled study minutes', () {
      expect(plan().scheduledStudyMinutes, 120);
    });

    test('T38: Calculates scheduled workload percentage', () {
      expect(plan().scheduledWorkloadPercentage, 100);

      expect(
        plan(
          blocks: [block(9, 10)],
          completedAssignments: 0,
        ).scheduledWorkloadPercentage,
        50,
      );
    });

    test('T39: Detects overlapping study blocks', () {
      expect(
        plan(
          blocks: [block(9, 11), block(10, 12)],
        ).hasOverlappingBlocks,
        isTrue,
      );

      expect(plan().hasOverlappingBlocks, isFalse);
    });

    test('T40: Identifies a fully scheduled plan', () {
      expect(plan().isFullyScheduled, isTrue);

      expect(
        plan(
          blocks: [block(9, 10)],
          completedAssignments: 0,
          unscheduled: const [
            UnscheduledAssignment(
              assignmentId: 'assignment-1',
              title: 'React Assignment',
              remainingMinutes: 60,
              reason:
                  UnscheduledReason.insufficientAvailability,
              explanation: 'Not enough available study time.',
            ),
          ],
        ).isFullyScheduled,
        isFalse,
      );
    });
  });
}
