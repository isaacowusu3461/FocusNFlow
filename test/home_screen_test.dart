import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/app_user.dart';
import 'package:focusnflow/models/app_config.dart';
import 'package:focusnflow/providers/remote_config_provider.dart';
import 'package:focusnflow/screens/dashboard/home_screen.dart';

// Use local configuration instead of connecting to Firebase
// during widget testing.
class TestAppConfigController extends AppConfigController {
  @override
  AppConfig build() {
    return const AppConfig(
      aiPlannerEnabled: true,
      graduateOptimizerEnabled: true,
      resourceSharingEnabled: true,
      campusBannerEnabled: false,
      campusBannerMessage: 'Welcome to FocusNFlow',
      maxOptimizationCandidates: 24,
    );
  }
}

void main() {
  const user = AppUser(
    uid: 'test-user',
    displayName: 'Test Student',
    email: 'student@example.com',
    courses: ['CSC 6360', 'CSC 6370'],
  );

  testWidgets('Dashboard displays personalized greeting and course count', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWith(TestAppConfigController.new),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: HomeScreen(user: user, onNavigate: (_) {}),
          ),
        ),
      ),
    );

    expect(find.textContaining(', Test!'), findsOneWidget);

    expect(find.text('2 courses added'), findsOneWidget);
  });

  testWidgets('AI planner shortcut selects the correct destination', (
    tester,
  ) async {
    int? selectedIndex;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWith(TestAppConfigController.new),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: HomeScreen(
              user: user,
              onNavigate: (index) {
                selectedIndex = index;
              },
            ),
          ),
        ),
      ),
    );

    final button = find.text('Open AI Planner');

    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();

    expect(selectedIndex, 5);
  });
}
