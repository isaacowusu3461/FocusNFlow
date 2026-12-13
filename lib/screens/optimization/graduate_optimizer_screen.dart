import '../../providers/analytics_provider.dart';

import 'dart:async';

import '../../providers/remote_config_provider.dart';
import '../../widgets/remote_feature_gate.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_user.dart';
import '../../providers/assignment_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/optimization_provider.dart';
import '../../providers/session_provider.dart';
import '../../widgets/optimization_results_card.dart';

import 'research_results_screen.dart';

class GraduateOptimizerScreen extends StatelessWidget {
  const GraduateOptimizerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RemoteFeatureGate(
      feature: RemoteFeature.graduateOptimizer,
      disabledBuilder: (context, child) => Scaffold(
        appBar: AppBar(title: const Text('Graduate Study Optimizer')),
        body: child,
      ),
      child: const _GraduateOptimizerScreenContent(),
    );
  }
}

class _GraduateOptimizerScreenContent extends ConsumerStatefulWidget {
  const _GraduateOptimizerScreenContent();

  @override
  ConsumerState<_GraduateOptimizerScreenContent> createState() =>
      _GraduateOptimizerScreenContentState();
}

class _GraduateOptimizerScreenContentState
    extends ConsumerState<_GraduateOptimizerScreenContent> {
  Widget _dropdown({
    required String label,
    required int value,
    required List<int> options,
    required String suffix,
    required ValueChanged<int> onChanged,
    required bool enabled,
  }) {
    final values = {...options, value}.toList()..sort();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            value: value,
            isExpanded: true,
            isDense: true,
            items: values.map((option) {
              return DropdownMenuItem<int>(
                value: option,
                child: Text('$option $suffix'),
              );
            }).toList(),
            onChanged: enabled
                ? (selected) {
                    if (selected != null) {
                      onChanged(selected);
                    }
                  }
                : null,
          ),
        ),
      ),
    );
  }

  Widget _buildSettings(
    GraduateOptimizationState state,
    GraduateOptimizationController controller,
  ) {
    final settings = state.settings;
    final enabled = !state.isGenerating;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Optimization preferences',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            _dropdown(
              label: 'Planning horizon',
              value: settings.planningDays,
              options: const [1, 3, 7, 14, 21, 30],
              suffix: 'days',
              enabled: enabled,
              onChanged: (value) {
                controller.updateSettings(
                  settings.copyWith(planningDays: value),
                );
              },
            ),
            _dropdown(
              label: 'Maximum daily study time',
              value: settings.dailyLimit,
              options: const [60, 120, 180, 240, 360, 480],
              suffix: 'minutes',
              enabled: enabled,
              onChanged: (value) {
                final blockMinutes = settings.blockMinutes > value
                    ? value
                    : settings.blockMinutes;

                controller.updateSettings(
                  settings.copyWith(
                    dailyLimit: value,
                    blockMinutes: blockMinutes,
                  ),
                );
              },
            ),
            _dropdown(
              label: 'Preferred study block',
              value: settings.blockMinutes,
              options: [
                15,
                25,
                30,
                45,
                60,
                90,
                120,
              ].where((value) => value <= settings.dailyLimit).toList(),
              suffix: 'minutes',
              enabled: enabled,
              onChanged: (value) {
                controller.updateSettings(
                  settings.copyWith(blockMinutes: value),
                );
              },
            ),
            _dropdown(
              label: 'Recovery break',
              value: settings.breakMinutes,
              options: const [0, 5, 10, 15, 20, 30],
              suffix: 'minutes',
              enabled: enabled,
              onChanged: (value) {
                controller.updateSettings(
                  settings.copyWith(breakMinutes: value),
                );
              },
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: enabled ? controller.reset : null,
                child: const Text('Reset preferences'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalPlan(AppUser user) {
    final candidateLimit = ref.watch(optimizationCandidateLimitProvider);

    final assignmentsAsync = ref.watch(assignmentsProvider);
    final sessionsAsync = ref.watch(calendarSessionsProvider);

    final state = ref.watch(graduateOptimizationProvider(user.uid));

    final controller = ref.read(
      graduateOptimizationProvider(user.uid).notifier,
    );

    final assignments = assignmentsAsync.asData?.value;
    final sessions = sessionsAsync.asData?.value;

    final isReady = assignments != null && sessions != null;

    final pending =
        assignments?.where((assignment) => !assignment.isCompleted).toList() ??
        [];

    final requiredMinutes = pending.fold<int>(
      0,
      (sum, assignment) => sum + assignment.estimatedMinutes,
    );

    final acceptedSessions =
        sessions?.where((session) {
          return !session.isCancelled &&
              session.endAt.isAfter(DateTime.now()) &&
              session.responseFor(user.uid) == 'accepted';
        }).length ??
        0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Personalized study optimization',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        const Text(
          'Generate a balanced study schedule using your '
          'assignments, profile availability, deadlines '
          'and accepted study sessions.',
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Current academic workload',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                if (isReady) ...[
                  Text('Pending assignments: ${pending.length}'),
                  Text('Required study time: $requiredMinutes min'),
                  Text('Accepted upcoming sessions: $acceptedSessions'),
                  const SizedBox(height: 8),
                  const Text(
                    'Availability is taken from your '
                    'saved profile preferences.',
                  ),
                ] else if (assignmentsAsync.hasError ||
                    sessionsAsync.hasError) ...[
                  const Text('Unable to load your scheduling data.'),
                  TextButton(
                    onPressed: () {
                      ref.invalidate(assignmentsProvider);
                      ref.invalidate(calendarSessionsProvider);
                    },
                    child: const Text('Retry'),
                  ),
                ] else
                  const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        _buildSettings(state, controller),
        Text(
          'Current optimization search limit: '
          '$candidateLimit candidates',
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('generate_graduate_plan_button'),
          onPressed: !isReady || state.isGenerating || !state.settings.isValid
              ? null
              : () {
                  final currentUser = ref.read(authStateProvider).asData?.value;

                  if (currentUser?.uid != user.uid) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Your account session has changed.'),
                      ),
                    );

                    return;
                  }
                  controller.generate(
                    user: user,
                    assignments: assignments,
                    sessions: sessions,
                    now: DateTime.now(),
                    candidateLimit: candidateLimit,
                  );

                  final generated = ref
                      .read(graduateOptimizationProvider(user.uid))
                      .result;

                  if (generated != null) {
                    unawaited(
                      ref
                          .read(analyticsServiceProvider)
                          .optimizedPlanGenerated(
                            candidateCount: generated.evaluatedCandidates,
                            assignmentCount:
                                generated.optimizedMetrics.totalAssignments,
                            planningDays: state.settings.planningDays,
                            isFeasible: generated.isFeasible,
                          ),
                    );
                  }
                },
          icon: const Icon(Icons.auto_awesome),
          label: Text(
            state.isGenerating ? 'Optimizing...' : 'Generate Optimized Plan',
          ),
        ),
        if (state.error != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                state.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
        ],
        if (state.result != null) ...[
          const SizedBox(height: 16),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'This result is a snapshot of your scheduling '
                'data at generation time. Generate a new plan '
                'after changing assignments, availability '
                'or study sessions.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          OptimizationResultsCard(
            result: state.result!,
            selectedView: state.selectedView,
            onViewChanged: controller.selectView,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: controller.clearResult,
            icon: const Icon(Icons.clear),
            label: const Text('Clear optimization result'),
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final profile = ref.watch(userProfileProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Graduate Study Optimizer'),
          bottom: TabBar(
            onTap: (index) {
              if (index == 1) {
                unawaited(
                  ref.read(analyticsServiceProvider).researchResultsViewed(),
                );
              }
            },
            tabs: const [
              Tab(icon: Icon(Icons.calendar_month), text: 'Personal Plan'),
              Tab(
                icon: Icon(Icons.analytics_outlined),
                text: 'Research Results',
              ),
            ],
          ),
        ),
        body: auth.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
              const Center(child: Text('Unable to verify your account.')),
          data: (firebaseUser) {
            if (firebaseUser == null) {
              return const Center(
                child: Text('Please sign in to use the study optimizer.'),
              );
            }

            return profile.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: FilledButton(
                  onPressed: () {
                    ref.invalidate(userProfileProvider);
                  },
                  child: const Text('Retry profile loading'),
                ),
              ),
              data: (user) {
                if (user == null || user.uid != firebaseUser.uid) {
                  return const Center(
                    child: Text('Your student profile is unavailable.'),
                  );
                }

                return TabBarView(
                  key: ValueKey('graduate_optimizer_${user.uid}'),
                  children: [
                    _buildPersonalPlan(user),
                    const ResearchResultsScreen(),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
