import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/evaluation/evaluation_dataset.dart';
import 'package:focusnflow/models/study_assignment.dart';

void main() {
  final dataset = EvaluationDataset.build();

  final scenarios = {for (final scenario in dataset) scenario.id: scenario};

  test('T1: Dataset contains exactly 20 scenarios', () {
    expect(dataset.length, 20);
  });

  test('T2: Scenario identifiers are unique', () {
    expect(scenarios.length, 20);
  });

  test('T3: Scenario identifiers follow fixed ordering', () {
    expect(
      dataset.map((item) => item.id).toList(),
      List.generate(
        20,
        (index) => 'E${(index + 1).toString().padLeft(2, '0')}',
      ),
    );
  });

  test('T4: Every scenario has descriptive metadata', () {
    for (final item in dataset) {
      expect(item.name, isNotEmpty);
      expect(item.description, isNotEmpty);
      expect(item.category, isNotEmpty);
    }
  });

  test('T5: Every scenario uses the fixed planning start', () {
    for (final item in dataset) {
      expect(item.input.planningStart, EvaluationDataset.planningStart);
    }
  });

  test('T6: Every scenario uses the fixed planning end', () {
    for (final item in dataset) {
      expect(item.input.planningEnd, EvaluationDataset.planningEnd);
    }
  });

  test('T7: Assignment identifiers are unique per scenario', () {
    for (final item in dataset) {
      final ids = item.input.assignments.map((assignment) => assignment.id);

      expect(ids.toSet().length, ids.length);
    }
  });

  test('T8: All assignment durations are valid', () {
    for (final item in dataset) {
      for (final assignment in item.input.assignments) {
        expect(
          StudyAssignment.isValidDuration(assignment.estimatedMinutes),
          isTrue,
        );
      }
    }
  });

  test('T9: All course codes are valid', () {
    for (final item in dataset) {
      for (final assignment in item.input.assignments) {
        expect(
          StudyAssignment.isValidCourseCode(assignment.courseCode),
          isTrue,
        );
      }
    }
  });

  test('T10: All availability windows have positive duration', () {
    for (final item in dataset) {
      for (final window in item.input.availableWindows) {
        expect(window.durationMinutes, greaterThan(0));
      }
    }
  });

  test('T11: Availability remains within planning horizon', () {
    for (final item in dataset) {
      for (final window in item.input.availableWindows) {
        expect(item.input.planningWindow.containsWindow(window), isTrue);
      }
    }
  });

  test('T12: Single assignment scenario has one assignment', () {
    expect(scenarios['E01']!.assignmentCount, 1);
  });

  test('T13: Heavy workload exceeds standard capacity', () {
    expect(scenarios['E04']!.requiredMinutes, greaterThan(1200));
  });

  test('T14: Insufficient availability has one short window', () {
    final item = scenarios['E06']!;

    expect(item.input.availableWindows.length, 1);
    expect(item.input.availableWindows.first.durationMinutes, 60);
    expect(item.requiredMinutes, 240);
  });

  test('T15: Missing prerequisite scenario contains missing ID', () {
    final assignments = scenarios['E10']!.input.assignments;

    expect(assignments.first.prerequisiteIds, contains('MISSING'));

    expect(assignments.any((item) => item.id == 'MISSING'), isFalse);
  });

  test('T16: Circular dependency scenario contains a cycle', () {
    final assignments = scenarios['E11']!.input.assignments;

    expect(assignments[0].prerequisiteIds, contains('A2'));
    expect(assignments[1].prerequisiteIds, contains('A1'));
  });

  test('T17: Overdue scenario has a passed deadline', () {
    final item = scenarios['E12']!;

    expect(
      item.input.assignments.first.deadline.isBefore(item.input.planningStart),
      isTrue,
    );
  });

  test('T18: Completed workload is excluded', () {
    final item = scenarios['E13']!;

    expect(item.assignmentCount, 2);
    expect(item.pendingAssignmentCount, 1);
    expect(item.requiredMinutes, 120);
  });

  test('T19: Empty workload scenario contains no assignments', () {
    expect(scenarios['E14']!.input.assignments, isEmpty);
  });

  test('T20: Empty availability scenario contains no windows', () {
    expect(scenarios['E15']!.input.availableWindows, isEmpty);
  });

  test('T21: Strict daily limit is configured correctly', () {
    expect(scenarios['E16']!.input.maxStudyMinutesPerDay, 60);
  });

  test('T22: Extended recovery scenario uses 30-minute breaks', () {
    expect(scenarios['E18']!.input.breakMinutes, 30);
  });

  test('T23: Complex scenario includes multiple courses', () {
    final courses = scenarios['E20']!.input.assignments
        .map((assignment) => assignment.courseCode)
        .toSet();

    expect(courses.length, 3);
  });

  test('T24: Dataset exports valid JSON', () {
    final encoded = jsonEncode(EvaluationDataset.toJson());

    final decoded = jsonDecode(encoded) as Map<String, dynamic>;

    expect(decoded['datasetVersion'], EvaluationDataset.version);
    expect((decoded['scenarios'] as List).length, 20);
  });

  test('T25: Dataset generation is reproducible', () {
    final first = jsonEncode(EvaluationDataset.toJson());
    final second = jsonEncode(EvaluationDataset.toJson());

    expect(first, second);
  });
}
