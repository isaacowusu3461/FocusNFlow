import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/saved_study_plan.dart';
import '../../providers/auth_provider.dart';
import '../../providers/study_plan_provider.dart';
import '../../services/study_plan_service.dart';
import '../../widgets/planner_schedule_card.dart';

class SavedPlansScreen extends ConsumerStatefulWidget {
  const SavedPlansScreen({super.key});

  @override
  ConsumerState<SavedPlansScreen> createState() => _SavedPlansScreenState();
}

class _SavedPlansScreenState extends ConsumerState<SavedPlansScreen> {
  final Set<String> _deletingIds = {};

  String _formatMinutes(int minutes) {
    final hours = minutes ~/ 60;
    final remaining = minutes % 60;

    if (hours == 0) return '${remaining}m';
    if (remaining == 0) return '${hours}h';

    return '${hours}h ${remaining}m';
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _deletePlan(String userId, SavedStudyPlan saved) async {
    if (_deletingIds.contains(saved.id)) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Study Plan?'),
        content: const Text(
          'This saved schedule will be permanently deleted. '
          'Your assignments will not be affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    final currentUser = ref.read(authStateProvider).asData?.value;

    if (currentUser?.uid != userId) {
      _showMessage('Your account has changed.');
      return;
    }

    setState(() {
      _deletingIds.add(saved.id);
    });

    try {
      await ref.read(studyPlanServiceProvider).deletePlan(saved.id);

      _showMessage('Study plan deleted successfully.');
    } catch (error) {
      _showMessage(StudyPlanService.errorMessage(error));
    } finally {
      if (mounted) {
        setState(() {
          _deletingIds.remove(saved.id);
        });
      }
    }
  }

  void _viewPlan(String userId, SavedStudyPlan saved) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SavedPlanDetailsScreen(userId: userId, saved: saved),
      ),
    );
  }

  Widget _planCard(String userId, SavedStudyPlan saved) {
    final plan = saved.plan;
    final localizations = MaterialLocalizations.of(context);

    final created = saved.createdAt ?? plan.generatedAt;

    final start = localizations.formatMediumDate(plan.planningStart.toLocal());

    final end = localizations.formatMediumDate(plan.planningEnd.toLocal());

    final deleting = _deletingIds.contains(saved.id);
    final expired = saved.isExpiredAt(DateTime.now());

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.calendar_month_outlined,
                  color: Theme.of(context).colorScheme.primary,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.strategyLabel,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        'Saved ${localizations.formatMediumDate(created.toLocal())}',
                      ),
                    ],
                  ),
                ),
                if (deleting)
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  IconButton(
                    tooltip: 'Delete saved plan',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _deletePlan(userId, saved),
                  ),
              ],
            ),
            const Divider(height: 24),
            Text('$start – $end'),
            if (expired)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Chip(label: Text('Past planning period')),
              ),
            const SizedBox(height: 12),
            Text(
              '${plan.scheduledWorkloadPercentage.toStringAsFixed(1)}% workload scheduled',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (plan.scheduledWorkloadPercentage / 100)
                  .clamp(0.0, 1.0)
                  .toDouble(),
            ),
            const SizedBox(height: 12),
            Text(
              '${plan.fullyScheduledAssignments}/'
              '${plan.totalAssignments} assignments scheduled',
            ),
            Text(
              '${_formatMinutes(plan.scheduledStudyMinutes)} '
              'of study time',
            ),
            Text(
              '${_formatMinutes(plan.unscheduledMinutes)} '
              'unscheduled',
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: deleting ? null : () => _viewPlan(userId, saved),
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('View Schedule'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).asData?.value;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Saved Study Plans')),
        body: const Center(child: Text('Sign in to view saved study plans.')),
      );
    }

    final plans = ref.watch(savedStudyPlansProvider(user.uid));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Study Plans'),
        actions: [
          IconButton(
            tooltip: 'Refresh saved plans',
            onPressed: () {
              ref.invalidate(savedStudyPlansProvider(user.uid));
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: plans.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48),
                const SizedBox(height: 12),
                Text(
                  StudyPlanService.errorMessage(error),
                  textAlign: TextAlign.center,
                ),
                TextButton(
                  onPressed: () {
                    ref.invalidate(savedStudyPlansProvider(user.uid));
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bookmark_border, size: 64),
                    SizedBox(height: 16),
                    Text('No saved study plans yet.'),
                    SizedBox(height: 8),
                    Text(
                      'Generate and save a study plan from '
                      'the AI Study Planner.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Saved plans are historical snapshots. '
                    'Generate a new plan when your assignments '
                    'or availability change. '
                    'The latest 50 plans are displayed.',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ...items.map((saved) => _planCard(user.uid, saved)),
            ],
          );
        },
      ),
    );
  }
}

class SavedPlanDetailsScreen extends ConsumerWidget {
  final String userId;
  final SavedStudyPlan saved;

  const SavedPlanDetailsScreen({
    super.key,
    required this.userId,
    required this.saved,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).asData?.value;

    if (user?.uid != userId) {
      return Scaffold(
        appBar: AppBar(title: const Text('Saved Schedule')),
        body: const Center(child: Text('This schedule is unavailable.')),
      );
    }

    final plan = saved.plan;

    return Scaffold(
      appBar: AppBar(title: const Text('Saved Schedule')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.strategyLabel,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'This is a previously saved schedule. '
                    'It has not been re-evaluated against '
                    'your current assignments or availability.',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${plan.scheduledWorkloadPercentage.toStringAsFixed(1)}% workload scheduled',
                  ),
                  Text(
                    '${plan.fullyScheduledAssignments}/'
                    '${plan.totalAssignments} assignments scheduled',
                  ),
                  Text('${plan.scheduledStudyMinutes} study minutes'),
                  Text('${plan.unscheduledMinutes} unscheduled minutes'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          PlannerScheduleCard(plan: plan),
        ],
      ),
    );
  }
}
