
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/app_user.dart';
import 'package:focusnflow/models/study_assignment.dart';
import 'package:focusnflow/providers/optimization_provider.dart';
import 'package:focusnflow/screens/optimization/research_results_screen.dart';
import 'package:focusnflow/widgets/optimization_results_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime(2027, 1, 11, 8);

  const user = AppUser(
    uid: 'student-1',
    displayName: 'Test Student',
    email: 'student@example.com',
    courses: ['CSC 6370'],
    preferences: {
      'availableDays': [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
      ],
      'studyStartMinutes': 540,
      'studyEndMinutes': 1020,
    },
  );

  final assignments = [
    StudyAssignment(
      id: 'assignment-1',
      title: 'Assignment One',
      courseCode: 'CSC 6370',
      deadline: now.add(const Duration(days: 5)),
      estimatedMinutes: 120,
    ),
    StudyAssignment(
      id: 'assignment-2',
      title: 'Assignment Two',
      courseCode: 'CSC 6370',
      deadline: now.add(const Duration(days: 6)),
      estimatedMinutes: 180,
    ),
  ];

  late ProviderContainer container;

  final provider = graduateOptimizationProvider('student-1');

  GraduateOptimizationController controller() {
    return container.read(provider.notifier);
  }

  void generate() {
    controller().generate(
      user: user,
      assignments: assignments,
      sessions: [],
      now: now,
    );
  }

  setUp(() {
    container = ProviderContainer();

    container.listen(
      provider,
      (_, _) {},
    );
  });

  tearDown(() {
    container.dispose();
  });

  // Verify that optimization preferences are validated correctly.
  group('Optimization settings', () {
    test('T1: Default settings are valid', () {
      const settings = GraduateOptimizationSettings();

      expect(settings.isValid, isTrue);
    });

    test('T2: Default planning horizon is seven days', () {
      const settings = GraduateOptimizationSettings();

      expect(settings.planningDays, 7);
    });

    test('T3: Rejects invalid planning horizon', () {
      const settings = GraduateOptimizationSettings(
        planningDays: 31,
      );

      expect(settings.isValid, isFalse);
    });

    test('T4: Rejects invalid daily limit', () {
      const settings = GraduateOptimizationSettings(
        dailyLimit: 721,
      );

      expect(settings.isValid, isFalse);
    });

    test('T5: Rejects block larger than daily limit', () {
      const settings = GraduateOptimizationSettings(
        dailyLimit: 30,
        blockMinutes: 60,
      );

      expect(settings.isValid, isFalse);
    });

    test('T6: Rejects negative recovery break', () {
      const settings = GraduateOptimizationSettings(
        breakMinutes: -1,
      );

      expect(settings.isValid, isFalse);
    });

    test('T7: Allows zero recovery break', () {
      const settings = GraduateOptimizationSettings(
        breakMinutes: 0,
      );

      expect(settings.isValid, isTrue);
    });

    test('T8: Copy preserves unchanged preferences', () {
      const settings = GraduateOptimizationSettings();

      final updated = settings.copyWith(
        planningDays: 14,
      );

      expect(updated.planningDays, 14);
      expect(updated.dailyLimit, settings.dailyLimit);
      expect(updated.blockMinutes, settings.blockMinutes);
      expect(updated.breakMinutes, settings.breakMinutes);
    });
  });

  // Verify optimization generation and provider state management.
  group('Optimization provider', () {
    test('T9: Initial state has no result', () {
      final state = container.read(provider);

      expect(state.hasResult, isFalse);
      expect(state.selectedCandidate, isNull);
    });

    test('T10: Optimized view is selected by default', () {
      expect(
        container.read(provider).selectedView,
        OptimizationView.optimized,
      );
    });

    test('T11: Generates a feasible personal schedule', () {
      generate();

      final state = container.read(provider);

      expect(state.hasResult, isTrue);
      expect(state.result!.isFeasible, isTrue);
      expect(state.error, isNull);
    });

    test('T12: Uses actual assignment workload', () {
      generate();

      expect(
        container.read(provider)
            .result!
            .optimizedMetrics
            .requiredMinutes,
        300,
      );
    });

    test('T13: Baseline view selects baseline candidate', () {
      generate();

      controller().selectView(
        OptimizationView.baseline,
      );

      final state = container.read(provider);

      expect(
        state.selectedCandidate,
        same(state.result!.baseline),
      );
    });

    test('T14: Intelligent view selects intelligent candidate', () {
      generate();

      controller().selectView(
        OptimizationView.intelligent,
      );

      final state = container.read(provider);

      expect(
        state.selectedCandidate,
        same(state.result!.intelligent),
      );
    });

    test('T15: Optimized view selects best candidate', () {
      generate();

      controller().selectView(
        OptimizationView.optimized,
      );

      final state = container.read(provider);

      expect(
        state.selectedCandidate,
        same(state.result!.selected),
      );
    });

    test('T16: Preference changes invalidate old result', () {
      generate();

      controller().updateSettings(
        const GraduateOptimizationSettings(
          planningDays: 14,
        ),
      );

      expect(container.read(provider).hasResult, isFalse);
    });

    test('T17: Clear removes result but preserves preferences', () {
      controller().updateSettings(
        const GraduateOptimizationSettings(
          planningDays: 14,
        ),
      );

      generate();

      controller().clearResult();

      final state = container.read(provider);

      expect(state.hasResult, isFalse);
      expect(state.settings.planningDays, 14);
    });

    test('T18: Reset restores default settings', () {
      controller().updateSettings(
        const GraduateOptimizationSettings(
          planningDays: 14,
        ),
      );

      controller().reset();

      expect(
        container.read(provider).settings.planningDays,
        7,
      );
    });

    test('T19: Invalid preferences prevent generation', () {
      controller().updateSettings(
        const GraduateOptimizationSettings(
          dailyLimit: 0,
        ),
      );

      generate();

      final state = container.read(provider);

      expect(state.hasResult, isFalse);
      expect(state.error, isNotNull);
    });

    test('T20: Rejects mismatched user identity', () {
      const anotherUser = AppUser(
        uid: 'student-2',
        displayName: 'Another Student',
        email: 'another@example.com',
      );

      controller().generate(
        user: anotherUser,
        assignments: assignments,
        sessions: [],
        now: now,
      );

      final state = container.read(provider);

      expect(state.hasResult, isFalse);
      expect(
        state.error,
        'Your account session has changed.',
      );
    });

    test('T21: Account providers maintain separate state', () {
      generate();

      final anotherProvider =
          graduateOptimizationProvider('student-2');

      container.listen(
        anotherProvider,
        (_, _) {},
      );

      expect(container.read(provider).hasResult, isTrue);

      expect(
        container.read(anotherProvider).hasResult,
        isFalse,
      );
    });

    test('T22: Empty workload is handled safely', () {
      controller().generate(
        user: user,
        assignments: [],
        sessions: [],
        now: now,
      );

      final result = container.read(provider).result!;

      expect(result.optimizedPlan.blocks, isEmpty);
      expect(result.isFeasible, isTrue);
    });

    test('T23: Insufficient availability reports remaining work', () {
      controller().updateSettings(
        const GraduateOptimizationSettings(
          planningDays: 1,
          dailyLimit: 60,
          blockMinutes: 30,
        ),
      );

      generate();

      final result = container.read(provider).result!;

      expect(
        result.optimizedMetrics.unscheduledMinutes,
        greaterThan(0),
      );

      expect(result.isFeasible, isTrue);
    });

    test('T24: Candidate count remains bounded', () {
      generate();

      expect(
        container.read(provider).result!.evaluatedCandidates,
        lessThanOrEqualTo(24),
      );
    });
  });

  // Verify research measurements and interface presentation.
  group('Research results and presentation', () {
    test('T25: Calculates percentage reduction correctly', () {
      expect(
        ResearchResultsScreen.reduction(100, 40),
        closeTo(60, 0.0001),
      );
    });

    test('T26: Handles zero baseline safely', () {
      expect(
        ResearchResultsScreen.reduction(0, 0),
        0,
      );
    });

    test('T27: Negative reduction represents an increase', () {
      expect(
        OptimizationResultsCard.percentageReduction(50, 75),
        closeTo(-50, 0.0001),
      );
    });

    testWidgets(
      'T28: Bundled research results contain verified scenarios',
      (tester) async {
        final data = await tester.runAsync(
          ResearchResultsScreen.loadResearchResults,
        );

        expect(data, isNotNull);

        final summary = data!['summary'] as Map;

        expect(summary['scenarioCount'], 20);
        expect(summary['feasibleOptimizedScenarios'], 20);
        expect(summary['worseThanBaseline'], 0);
        expect(summary['improvedOverBaseline'], 13);
        expect(summary['matchedBaseline'], 7);
        expect(summary['totalCandidates'], 428);
        expect(summary['rejectedCandidates'], 78);
      },
    );

    testWidgets(
      'T29: Results display strategy comparison',
      (tester) async {
        generate();

        final result = container.read(provider).result!;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: OptimizationResultsCard(
                  result: result,
                  selectedView: OptimizationView.optimized,
                  onViewChanged: (_) {},
                ),
              ),
            ),
          ),
        );

        expect(
          find.text('Strategy comparison'),
          findsOneWidget,
        );

        expect(
          find.text('Feasible schedule'),
          findsOneWidget,
        );

        expect(
          find.text('Optimization search'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'T30: Strategy selection invokes the correct callback',
      (tester) async {
        generate();

        final result = container.read(provider).result!;

        OptimizationView? selected;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: OptimizationResultsCard(
                  result: result,
                  selectedView: OptimizationView.optimized,
                  onViewChanged: (value) {
                    selected = value;
                  },
                ),
              ),
            ),
          ),
        );

        await tester.tap(
          find.text('Baseline').first,
        );

        await tester.pump();

        expect(selected, OptimizationView.baseline);
      },
    );
  });
}
