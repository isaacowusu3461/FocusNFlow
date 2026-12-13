import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/app_user.dart';
import 'package:focusnflow/models/study_assignment.dart';
import 'package:focusnflow/models/study_plan.dart';
import 'package:focusnflow/providers/planner_provider.dart';
import 'package:focusnflow/widgets/planner_metrics_card.dart';
import 'package:focusnflow/widgets/planner_schedule_card.dart';
import 'package:focusnflow/widgets/planner_comparison_card.dart';

void main() {
  final now = DateTime(2026, 12, 14, 8);

  const user = AppUser(
    uid: 'student-1',
    displayName: 'Test Student',
    email: 'student@example.com',
    courses: ['CSC 6370'],
    preferences: {
      'availableDays': ['Monday', 'Tuesday'],
      'studyStartMinutes': 540,
      'studyEndMinutes': 1020,
    },
  );

  StudyAssignment assignment({
    String id = 'a',
    int minutes = 120,
    DateTime? deadline,
  }) {
    return StudyAssignment(
      id: id,
      title: 'Assignment $id',
      courseCode: 'CSC 6370',
      deadline: deadline ?? DateTime(2026, 12, 15, 17),
      estimatedMinutes: minutes,
    );
  }

  late ProviderContainer container;
  late PlannerController controller;
  late ProviderSubscription<PlannerState> subscription;

  setUp(() {
    container = ProviderContainer();

    subscription = container.listen(
      plannerProvider(user.uid),
      (_, _) {},
      fireImmediately: true,
    );

    controller = container.read(plannerProvider(user.uid).notifier);
  });

  tearDown(() {
    subscription.close();
    container.dispose();
  });

  PlannerState readState() {
    return container.read(plannerProvider(user.uid));
  }

  void generate({List<StudyAssignment>? assignments}) {
    controller.generate(
      user: user,
      assignments: assignments ?? [assignment()],
      sessions: [],
      now: now,
    );
  }

  StudyBlock block({
    required DateTime start,
    int minutes = 60,
    String id = 'a',
  }) {
    return StudyBlock(
      assignmentId: id,
      title: 'Assignment $id',
      courseCode: 'CSC 6370',
      start: start,
      end: start.add(Duration(minutes: minutes)),
      type: StudyBlockType.study,
      explanation: 'Test scheduling explanation.',
    );
  }

  group('Planner settings', () {
    test('T1: Uses default planning preferences', () {
      const settings = PlannerSettings();

      expect(settings.planningDays, 7);
      expect(settings.maxStudyMinutesPerDay, 240);
      expect(settings.preferredBlockMinutes, 60);
      expect(settings.breakMinutes, 10);
    });

    test('T2: Default settings are valid', () {
      expect(const PlannerSettings().isValid, isTrue);
    });

    test('T3: Rejects an invalid planning period', () {
      expect(const PlannerSettings(planningDays: 0).isValid, isFalse);

      expect(const PlannerSettings(planningDays: 31).isValid, isFalse);
    });

    test('T4: Rejects invalid daily study limits', () {
      expect(const PlannerSettings(maxStudyMinutesPerDay: 0).isValid, isFalse);
    });

    test('T5: Rejects study blocks exceeding daily limits', () {
      expect(
        const PlannerSettings(
          maxStudyMinutesPerDay: 60,
          preferredBlockMinutes: 90,
        ).isValid,
        isFalse,
      );
    });

    test('T6: Rejects invalid break duration', () {
      expect(const PlannerSettings(breakMinutes: -1).isValid, isFalse);
    });

    test('T7: Supports zero-minute breaks', () {
      expect(const PlannerSettings(breakMinutes: 0).isValid, isTrue);
    });

    test('T8: Copies settings without changing other values', () {
      const original = PlannerSettings();

      final updated = original.copyWith(planningDays: 14);

      expect(updated.planningDays, 14);
      expect(updated.preferredBlockMinutes, 60);
      expect(original.planningDays, 7);
    });
  });

  group('Planner state management', () {
    test('T9: Starts without a generated result', () {
      expect(readState().hasResult, isFalse);
      expect(readState().isGenerating, isFalse);
    });

    test('T10: Defaults to intelligent scheduling', () {
      expect(readState().selectedStrategy, SchedulingStrategy.intelligent);
    });

    test('T11: Updates planning preferences', () {
      controller.updateSettings(const PlannerSettings(planningDays: 14));

      expect(readState().settings.planningDays, 14);
    });

    test('T12: Generates both scheduling strategies', () {
      generate();

      final result = readState().result!;

      expect(result.intelligentPlan.strategy, SchedulingStrategy.intelligent);

      expect(result.baselinePlan.strategy, SchedulingStrategy.deadlineFirst);
    });

    test('T13: Evaluates both generated schedules', () {
      generate();

      expect(readState().result!.bothFeasible, isTrue);
    });

    test('T14: Generates a complete schedule for feasible work', () {
      generate();

      expect(readState().selectedMetrics!.isComplete, isTrue);
    });

    test('T15: Supports switching scheduling strategies', () {
      generate();

      controller.selectStrategy(SchedulingStrategy.deadlineFirst);

      expect(
        readState().selectedPlan!.strategy,
        SchedulingStrategy.deadlineFirst,
      );
    });

    test('T16: Returns the selected strategy metrics', () {
      generate();

      controller.selectStrategy(SchedulingStrategy.deadlineFirst);

      expect(readState().selectedMetrics, readState().result!.baselineMetrics);
    });

    test('T17: Changing settings clears outdated results', () {
      generate();

      controller.updateSettings(const PlannerSettings(planningDays: 14));

      expect(readState().hasResult, isFalse);
    });

    test('T18: Clears results without resetting settings', () {
      controller.updateSettings(const PlannerSettings(planningDays: 14));

      generate();
      controller.clearResult();

      expect(readState().hasResult, isFalse);
      expect(readState().settings.planningDays, 14);
    });

    test('T19: Resets planner preferences', () {
      controller.updateSettings(const PlannerSettings(planningDays: 14));

      generate();
      controller.reset();

      expect(readState().settings.planningDays, 7);
      expect(readState().hasResult, isFalse);
    });

    test('T20: Rejects invalid planning settings', () {
      controller.updateSettings(const PlannerSettings(planningDays: 0));

      generate();

      expect(readState().error, isNotNull);
      expect(readState().hasResult, isFalse);
    });

    test('T21: Handles empty assignment workload', () {
      generate(assignments: []);

      expect(readState().hasResult, isTrue);
      expect(readState().selectedMetrics!.requiredMinutes, 0);
    });

    test('T22: Reports incomplete schedules', () {
      controller.updateSettings(
        const PlannerSettings(planningDays: 1, maxStudyMinutesPerDay: 60),
      );

      generate(assignments: [assignment(minutes: 240)]);

      expect(readState().selectedMetrics!.unscheduledMinutes, 180);
    });

    test('T23: Rejects a mismatched account', () {
      const otherUser = AppUser(
        uid: 'student-2',
        displayName: 'Other Student',
        email: 'other@example.com',
      );

      controller.generate(
        user: otherUser,
        assignments: [assignment()],
        sessions: [],
        now: now,
      );

      expect(readState().error, contains('account'));
      expect(readState().hasResult, isFalse);
    });

    test('T24: Separates planner state by account', () {
      generate();

      final otherState = container.read(plannerProvider('student-2'));

      expect(readState().hasResult, isTrue);
      expect(otherState.hasResult, isFalse);
    });
  });

  group('Schedule presentation', () {
    test('T25: Groups study blocks by date', () {
      final grouped = PlannerScheduleCard.groupBlocksByDay([
        block(start: DateTime(2026, 12, 14, 9)),
        block(start: DateTime(2026, 12, 15, 9)),
      ]);

      expect(grouped.length, 2);
    });

    test('T26: Sorts blocks within each day', () {
      final grouped = PlannerScheduleCard.groupBlocksByDay([
        block(start: DateTime(2026, 12, 14, 11)),
        block(start: DateTime(2026, 12, 14, 9)),
      ]);

      expect(grouped.values.first.first.start.hour, 9);
    });

    test('T27: Handles empty study blocks', () {
      expect(PlannerScheduleCard.groupBlocksByDay([]), isEmpty);
    });

    test('T28: Reports equal workload performance', () {
      generate();

      final summary = PlannerComparisonCard.comparisonSummary(
        readState().result!,
      );

      expect(summary, contains('same'));
    });

    testWidgets('T29: Displays schedule evaluation results', (tester) async {
      generate();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PlannerMetricsCard(metrics: readState().selectedMetrics!),
            ),
          ),
        ),
      );

      expect(find.text('Schedule Results'), findsOneWidget);
      expect(find.text('100.0% of workload scheduled'), findsOneWidget);
    });

    testWidgets('T30: Displays daily study schedule', (tester) async {
      generate();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PlannerScheduleCard(plan: readState().selectedPlan!),
            ),
          ),
        ),
      );

      expect(find.text('Daily Study Schedule'), findsOneWidget);

      expect(find.text('Assignment a'), findsWidgets);
    });

    testWidgets('T31: Displays empty schedule state', (tester) async {
      generate(assignments: []);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PlannerScheduleCard(plan: readState().selectedPlan!),
            ),
          ),
        ),
      );

      expect(find.text('No study blocks were scheduled.'), findsOneWidget);
    });

    testWidgets('T32: Displays unscheduled assignments', (tester) async {
      controller.updateSettings(
        const PlannerSettings(planningDays: 1, maxStudyMinutesPerDay: 60),
      );

      generate(assignments: [assignment(minutes: 240)]);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PlannerScheduleCard(plan: readState().selectedPlan!),
            ),
          ),
        ),
      );

      expect(find.text('Unscheduled Assignments'), findsOneWidget);

      expect(find.text('180 minutes remaining'), findsOneWidget);
    });

    testWidgets('T33: Displays strategy comparison', (tester) async {
      generate();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PlannerComparisonCard(result: readState().result!),
            ),
          ),
        ),
      );

      expect(find.text('Compare Scheduling Strategies'), findsOneWidget);

      expect(find.text('Intelligent Planner'), findsOneWidget);

      expect(find.text('Deadline-First Baseline'), findsOneWidget);
    });

    testWidgets('T34: Opens scheduling explanation', (tester) async {
      generate();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PlannerScheduleCard(plan: readState().selectedPlan!),
            ),
          ),
        ),
      );

      await tester.tap(find.byTooltip('Scheduling explanation').first);

      await tester.pumpAndSettle();

      expect(find.text('Scheduling Explanation'), findsOneWidget);

      expect(find.text('Close'), findsOneWidget);
    });

    testWidgets('T35: Displays constraint evaluation', (tester) async {
      generate();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PlannerMetricsCard(metrics: readState().selectedMetrics!),
            ),
          ),
        ),
      );

      final tile = find.text('Constraint Evaluation');

      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();

      expect(find.text('Deadline violations'), findsOneWidget);

      expect(find.text('Prerequisite violations'), findsOneWidget);
    });
  });
}
