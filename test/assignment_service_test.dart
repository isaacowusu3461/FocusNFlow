import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/models/study_assignment.dart';
import 'package:focusnflow/services/assignment_service.dart';

void main() {
  final now = DateTime(2026, 12, 13, 9);

  StudyAssignment assignment({
    String id = 'a',
    String title = 'React Assignment',
    String description = '',
    String course = 'CSC 6370',
    int minutes = 60,
    DateTime? deadline,
    List<String> prerequisites = const [],
    AssignmentStatus status = AssignmentStatus.pending,
    AssignmentDifficulty difficulty = AssignmentDifficulty.medium,
  }) {
    return StudyAssignment(
      id: id,
      title: title,
      description: description,
      courseCode: course,
      estimatedMinutes: minutes,
      deadline: deadline ?? now.add(const Duration(days: 2)),
      prerequisiteIds: prerequisites,
      status: status,
      difficulty: difficulty,
    );
  }

  group('Course normalization', () {
    test('T1: Normalizes lowercase course codes', () {
      expect(AssignmentService.normalizeCourse('csc 6370'), 'CSC 6370');
    });

    test('T2: Inserts missing course separator', () {
      expect(AssignmentService.normalizeCourse('CSC6370'), 'CSC 6370');
    });

    test('T3: Removes unnecessary whitespace', () {
      expect(AssignmentService.normalizeCourse('  csc   6370  '), 'CSC 6370');
    });
  });

  group('Assignment validation', () {
    test('T4: Accepts a valid assignment', () {
      expect(
        AssignmentService.validateAssignment(assignment(), now: now),
        isNull,
      );
    });

    test('T5: Rejects a short title', () {
      expect(
        AssignmentService.validateAssignment(assignment(title: 'A'), now: now),
        isNotNull,
      );
    });

    test('T6: Rejects an excessively long description', () {
      expect(
        AssignmentService.validateAssignment(
          assignment(description: List.filled(1001, 'a').join()),
          now: now,
        ),
        isNotNull,
      );
    });

    test('T7: Rejects an invalid course code', () {
      expect(
        AssignmentService.validateAssignment(
          assignment(course: 'Invalid'),
          now: now,
        ),
        isNotNull,
      );
    });

    test('T8: Rejects a duration below the minimum', () {
      expect(
        AssignmentService.validateAssignment(assignment(minutes: 14), now: now),
        isNotNull,
      );
    });

    test('T9: Rejects a duration above the maximum', () {
      expect(
        AssignmentService.validateAssignment(
          assignment(minutes: 2401),
          now: now,
        ),
        isNotNull,
      );
    });

    test('T10: Rejects past deadlines for new assignments', () {
      expect(
        AssignmentService.validateAssignment(
          assignment(deadline: now.subtract(const Duration(days: 1))),
          now: now,
        ),
        isNotNull,
      );
    });

    test('T11: Allows editing an existing overdue assignment', () {
      expect(
        AssignmentService.validateAssignment(
          assignment(deadline: now.subtract(const Duration(days: 1))),
          now: now,
          requireFutureDeadline: false,
        ),
        isNull,
      );
    });

    test('T12: Rejects a self prerequisite', () {
      expect(
        AssignmentService.validateAssignment(
          assignment(prerequisites: ['a']),
          now: now,
        ),
        isNotNull,
      );
    });
  });

  group('Assignment dependencies', () {
    test('T13: Accepts independent assignments', () {
      expect(
        AssignmentService.hasCircularDependency([
          assignment(id: 'a'),
          assignment(id: 'b'),
        ]),
        isFalse,
      );
    });

    test('T14: Accepts a valid dependency chain', () {
      expect(
        AssignmentService.hasCircularDependency([
          assignment(id: 'a', prerequisites: ['b']),
          assignment(id: 'b', prerequisites: ['c']),
          assignment(id: 'c'),
        ]),
        isFalse,
      );
    });

    test('T15: Detects a direct circular dependency', () {
      expect(
        AssignmentService.hasCircularDependency([
          assignment(id: 'a', prerequisites: ['b']),
          assignment(id: 'b', prerequisites: ['a']),
        ]),
        isTrue,
      );
    });

    test('T16: Detects an indirect circular dependency', () {
      expect(
        AssignmentService.hasCircularDependency([
          assignment(id: 'a', prerequisites: ['b']),
          assignment(id: 'b', prerequisites: ['c']),
          assignment(id: 'c', prerequisites: ['a']),
        ]),
        isTrue,
      );
    });

    test('T17: Detects a self dependency', () {
      expect(
        AssignmentService.hasCircularDependency([
          assignment(id: 'a', prerequisites: ['a']),
        ]),
        isTrue,
      );
    });

    test('T18: Accepts shared prerequisites', () {
      expect(
        AssignmentService.hasCircularDependency([
          assignment(id: 'a', prerequisites: ['c']),
          assignment(id: 'b', prerequisites: ['c']),
          assignment(id: 'c'),
        ]),
        isFalse,
      );
    });

    test('T19: Detects missing prerequisites', () {
      expect(
        AssignmentService.hasMissingPrerequisites(
          assignment(prerequisites: ['missing']),
          [],
        ),
        isTrue,
      );
    });

    test('T20: Accepts existing prerequisites', () {
      expect(
        AssignmentService.hasMissingPrerequisites(
          assignment(prerequisites: ['b']),
          [assignment(id: 'b')],
        ),
        isFalse,
      );
    });

    test('T21: Detects dependent assignments before deletion', () {
      expect(
        AssignmentService.hasDependentAssignments('a', [
          assignment(id: 'a'),
          assignment(id: 'b', prerequisites: ['a']),
        ]),
        isTrue,
      );
    });

    test('T22: Allows deletion of an independent assignment', () {
      expect(
        AssignmentService.hasDependentAssignments('a', [
          assignment(id: 'a'),
          assignment(id: 'b'),
        ]),
        isFalse,
      );
    });
  });

  group('Assignment filtering', () {
    final assignments = [
      assignment(
        id: 'a',
        title: 'React Project',
        difficulty: AssignmentDifficulty.hard,
      ),
      assignment(
        id: 'b',
        title: 'Flutter Project',
        description: 'Firebase integration',
        course: 'CSC 6360',
        difficulty: AssignmentDifficulty.medium,
        status: AssignmentStatus.completed,
      ),
      assignment(
        id: 'c',
        title: 'Architecture Homework',
        course: 'CSC 8210',
        difficulty: AssignmentDifficulty.easy,
        deadline: now.subtract(const Duration(days: 1)),
      ),
    ];

    test('T23: Searches assignment titles', () {
      final results = AssignmentService.filterAssignments(
        assignments,
        search: 'REACT',
      );

      expect(results.single.id, 'a');
    });

    test('T24: Searches assignment descriptions', () {
      final results = AssignmentService.filterAssignments(
        assignments,
        search: 'firebase',
      );

      expect(results.single.id, 'b');
    });

    test('T25: Filters by course', () {
      final results = AssignmentService.filterAssignments(
        assignments,
        courseCode: 'CSC 8210',
      );

      expect(results.single.id, 'c');
    });

    test('T26: Filters completed assignments', () {
      final results = AssignmentService.filterAssignments(
        assignments,
        status: AssignmentStatus.completed,
      );

      expect(results.single.id, 'b');
    });

    test('T27: Filters by difficulty', () {
      final results = AssignmentService.filterAssignments(
        assignments,
        difficulty: AssignmentDifficulty.hard,
      );

      expect(results.single.id, 'a');
    });

    test('T28: Filters overdue assignments', () {
      final results = AssignmentService.filterAssignments(
        assignments,
        overdueOnly: true,
        now: now,
      );

      expect(results.single.id, 'c');
    });

    test('T29: Supports combined filters', () {
      final results = AssignmentService.filterAssignments(
        assignments,
        search: 'project',
        status: AssignmentStatus.pending,
        difficulty: AssignmentDifficulty.hard,
      );

      expect(results.single.id, 'a');
    });

    test('T30: Sorts filtered assignments by deadline', () {
      final results = AssignmentService.filterAssignments(assignments);

      expect(results.map((item) => item.id).toList(), ['c', 'a', 'b']);
    });
  });
}
