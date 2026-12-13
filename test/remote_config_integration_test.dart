import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/app_config.dart';
import 'package:focusnflow/models/scheduling_input.dart';
import 'package:focusnflow/models/study_assignment.dart';
import 'package:focusnflow/providers/remote_config_provider.dart';
import 'package:focusnflow/services/graduate_optimization_engine.dart';
import 'package:focusnflow/widgets/campus_announcement_banner.dart';
import 'package:focusnflow/widgets/remote_feature_gate.dart';

class TestConfigController extends AppConfigController {
  final AppConfig initialConfig;

  TestConfigController(this.initialConfig);

  @override
  AppConfig build() => initialConfig;

  void update(AppConfig configuration) {
    state = configuration;
  }
}

void main() {
  Future<ProviderContainer> mountWidget(
    WidgetTester tester,
    Widget child, {
    AppConfig configuration = AppConfig.defaults,
  }) async {
    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWith(
          () => TestConfigController(configuration),
        ),
      ],
    );

    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: Scaffold(body: child)),
      ),
    );

    await tester.pumpAndSettle();

    return container;
  }

  void updateConfiguration(
    ProviderContainer container,
    AppConfig configuration,
  ) {
    final controller =
        container.read(appConfigProvider.notifier) as TestConfigController;

    controller.update(configuration);
  }

  group('Remote Config feature gates', () {
    for (final feature in RemoteFeature.values) {
      testWidgets('${feature.name}: enabled content is visible', (
        tester,
      ) async {
        await mountWidget(
          tester,
          RemoteFeatureGate(
            feature: feature,
            child: const Text('Feature content'),
          ),
        );

        expect(find.text('Feature content'), findsOneWidget);
      });

      testWidgets('${feature.name}: disabled content is hidden', (
        tester,
      ) async {
        await mountWidget(
          tester,
          RemoteFeatureGate(
            feature: feature,
            child: const Text('Feature content'),
          ),
          configuration: const AppConfig(
            aiPlannerEnabled: false,
            graduateOptimizerEnabled: false,
            resourceSharingEnabled: false,
          ),
        );

        expect(find.text('Feature content'), findsNothing);

        expect(
          find.text('This feature is temporarily unavailable.'),
          findsOneWidget,
        );
      });
    }

    testWidgets('Live update disables an open feature', (tester) async {
      final container = await mountWidget(
        tester,
        const RemoteFeatureGate(
          feature: RemoteFeature.aiPlanner,
          child: Text('AI content'),
        ),
      );

      expect(find.text('AI content'), findsOneWidget);

      updateConfiguration(container, const AppConfig(aiPlannerEnabled: false));

      await tester.pumpAndSettle();

      expect(find.text('AI content'), findsNothing);
    });

    testWidgets('Live update restores a disabled feature', (tester) async {
      final container = await mountWidget(
        tester,
        const RemoteFeatureGate(
          feature: RemoteFeature.aiPlanner,
          child: Text('AI content'),
        ),
        configuration: const AppConfig(aiPlannerEnabled: false),
      );

      updateConfiguration(container, AppConfig.defaults);

      await tester.pumpAndSettle();

      expect(find.text('AI content'), findsOneWidget);
    });

    testWidgets('Disabled route retains its AppBar', (tester) async {
      await mountWidget(
        tester,
        RemoteFeatureGate(
          feature: RemoteFeature.resourceSharing,
          disabledBuilder: (context, child) => Scaffold(
            appBar: AppBar(title: const Text('Study Resources')),
            body: child,
          ),
          child: const Text('Resources content'),
        ),
        configuration: const AppConfig(resourceSharingEnabled: false),
      );

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('Resources content'), findsNothing);
    });
  });

  group('Campus announcement', () {
    testWidgets('Announcement is hidden by default', (tester) async {
      await mountWidget(tester, const CampusAnnouncementBanner());

      expect(find.byKey(const Key('campus_announcement_banner')), findsNothing);
    });

    testWidgets('Enabled announcement displays its message', (tester) async {
      await mountWidget(
        tester,
        const CampusAnnouncementBanner(),
        configuration: const AppConfig(
          campusBannerEnabled: true,
          campusBannerMessage: 'Remote Config test',
        ),
      );

      expect(find.text('Remote Config test'), findsOneWidget);
    });

    testWidgets('Announcement appears after live update', (tester) async {
      final container = await mountWidget(
        tester,
        const CampusAnnouncementBanner(),
      );

      updateConfiguration(
        container,
        const AppConfig(
          campusBannerEnabled: true,
          campusBannerMessage: 'New announcement',
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('New announcement'), findsOneWidget);
    });

    testWidgets('Announcement text updates dynamically', (tester) async {
      final container = await mountWidget(
        tester,
        const CampusAnnouncementBanner(),
        configuration: const AppConfig(
          campusBannerEnabled: true,
          campusBannerMessage: 'Original message',
        ),
      );

      updateConfiguration(
        container,
        const AppConfig(
          campusBannerEnabled: true,
          campusBannerMessage: 'Updated message',
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Original message'), findsNothing);

      expect(find.text('Updated message'), findsOneWidget);
    });

    testWidgets('Announcement can be removed remotely', (tester) async {
      final container = await mountWidget(
        tester,
        const CampusAnnouncementBanner(),
        configuration: const AppConfig(campusBannerEnabled: true),
      );

      updateConfiguration(container, AppConfig.defaults);

      await tester.pumpAndSettle();

      expect(find.byKey(const Key('campus_announcement_banner')), findsNothing);
    });
  });

  group('Remote optimization candidate budget', () {
    final start = DateTime(2027, 1, 11, 9);
    final end = DateTime(2027, 1, 18);

    final input = SchedulingInput(
      assignments: [
        StudyAssignment(
          id: 'assignment_1',
          title: 'Programming assignment',
          courseCode: 'CSC 6360',
          deadline: DateTime(2027, 1, 16, 18),
          estimatedMinutes: 360,
        ),
      ],
      availableWindows: List.generate(
        5,
        (index) => StudyTimeWindow(
          start: DateTime(2027, 1, 11 + index, 9),
          end: DateTime(2027, 1, 11 + index, 17),
        ),
      ),
      planningStart: start,
      planningEnd: end,
    );

    const engine = GraduateOptimizationEngine();

    test('Default search remains bounded by 24', () {
      final result = engine.optimize(input);

      expect(result.evaluatedCandidates, lessThanOrEqualTo(24));
      expect(result.isFeasible, isTrue);
    });

    test('Candidate limit of two preserves both strategies', () {
      final result = engine.optimize(input, candidateLimit: 2);

      expect(result.evaluatedCandidates, 2);
      expect(result.candidates, contains(result.baseline));
      expect(result.candidates, contains(result.intelligent));
    });

    test('Candidate limit of four is enforced', () {
      final result = engine.optimize(input, candidateLimit: 4);

      expect(result.evaluatedCandidates, lessThanOrEqualTo(4));
    });

    test('Candidate limit of eight is enforced', () {
      final result = engine.optimize(input, candidateLimit: 8);

      expect(result.evaluatedCandidates, lessThanOrEqualTo(8));
    });

    test('Invalid low candidate limit is clamped', () {
      final result = engine.optimize(input, candidateLimit: -5);

      expect(result.evaluatedCandidates, 2);
    });

    test('Invalid high candidate limit is clamped', () {
      final result = engine.optimize(input, candidateLimit: 100);

      expect(result.evaluatedCandidates, lessThanOrEqualTo(24));
    });

    test('Explicit default preserves research behavior', () {
      final original = engine.optimize(input);

      final configured = engine.optimize(input, candidateLimit: 24);

      expect(configured.evaluatedCandidates, original.evaluatedCandidates);

      expect(
        configured.optimizedMetrics.toJson(),
        original.optimizedMetrics.toJson(),
      );
    });

    test('Reduced search still produces a feasible result', () {
      final result = engine.optimize(input, candidateLimit: 2);

      expect(result.isFeasible, isTrue);
      expect(result.optimizedMetrics.constraintViolations, 0);
    });
  });
}
