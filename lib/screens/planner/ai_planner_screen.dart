import '../../providers/analytics_provider.dart';

import 'dart:async';

import '../../widgets/remote_feature_gate.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_user.dart';
import '../../models/study_assignment.dart';
import '../../models/study_plan.dart';
import '../../models/study_session.dart';
import '../../providers/assignment_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/planner_provider.dart';
import '../../providers/study_plan_provider.dart';
import '../../services/study_plan_service.dart';
import '../../providers/session_provider.dart';
import '../../services/scheduling_input_builder.dart';
import '../../widgets/planner_comparison_card.dart';
import '../../widgets/planner_metrics_card.dart';
import '../../widgets/planner_schedule_card.dart';
import 'assignments_screen.dart';
import 'saved_plans_screen.dart';

class AIPlannerScreen extends StatelessWidget {
  const AIPlannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RemoteFeatureGate(
      feature: RemoteFeature.aiPlanner,
      child: _AIPlannerScreenContent(),
    );
  }
}

class _AIPlannerScreenContent extends ConsumerStatefulWidget {
  const _AIPlannerScreenContent();

  @override
  ConsumerState<_AIPlannerScreenContent> createState() =>
      _AIPlannerScreenContentState();
}

class _AIPlannerScreenContentState
    extends ConsumerState<_AIPlannerScreenContent> {
  bool _showAssignments = false;
  bool _isSavingPlan = false;

  final Set<StudyPlan> _savedPlans = {};

  Future<void> _saveStudyPlan(PlannerState planner) async {
    if (_isSavingPlan) return;

    final analytics = ref.read(analyticsServiceProvider);

    final result = planner.result;
    final plan = planner.selectedPlan;
    final metrics = planner.selectedMetrics;

    final user = ref.read(authStateProvider).asData?.value;

    if (user == null || result == null || plan == null || metrics == null) {
      _showMessage('Generate a study plan first.');
      return;
    }

    if (!metrics.isFeasible) {
      _showMessage('An invalid schedule cannot be saved.');
      return;
    }

    if (_savedPlans.contains(plan)) {
      _showMessage('This generated plan is already saved.');
      return;
    }

    setState(() {
      _isSavingPlan = true;
    });

    try {
      await ref
          .read(studyPlanServiceProvider)
          .savePlan(
            expectedUserId: user.uid,
            result: result,
            strategy: planner.selectedStrategy,
          );

      unawaited(
        analytics.studyPlanSaved(
          strategy: planner.selectedStrategy == SchedulingStrategy.deadlineFirst
              ? 'deadline_first'
              : 'intelligent',
        ),
      );

      if (!mounted) return;

      if (ref.read(authStateProvider).asData?.value?.uid != user.uid) {
        return;
      }

      setState(() {
        _savedPlans.add(plan);
      });

      _showMessage('Study plan saved successfully.');
    } catch (error) {
      if (!mounted) return;

      _showMessage(StudyPlanService.errorMessage(error));
    } finally {
      if (mounted) {
        setState(() {
          _isSavingPlan = false;
        });
      }
    }
  }

  void _openSavedPlans() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const SavedPlansScreen()));
  }

  String _formatMinutes(int minutes) {
    final hours = minutes ~/ 60;
    final remaining = minutes % 60;

    if (hours == 0) return '$remaining minutes';
    if (remaining == 0) return '${hours}h';

    return '${hours}h ${remaining}m';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _settingDropdown({
    required String label,
    required int value,
    required List<int> options,
    required String Function(int) format,
    required ValueChanged<int>? onChanged,
  }) {
    final values = <int>{...options, value}.toList()..sort();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<int>(
        key: ValueKey('${label}_$value'),
        initialValue: value,
        decoration: InputDecoration(labelText: label),
        items: values.map((option) {
          return DropdownMenuItem<int>(
            value: option,
            child: Text(format(option)),
          );
        }).toList(),
        onChanged: onChanged == null
            ? null
            : (selected) {
                if (selected != null) {
                  onChanged(selected);
                }
              },
      ),
    );
  }

  Widget _availabilityCard(
    BuildContext context,
    AppUser user,
    List<StudyAssignment> assignments,
    List<StudySession> sessions,
  ) {
    final days = SchedulingInputBuilder.parseAvailableDays(
      user.preferences['availableDays'],
    );

    final start = SchedulingInputBuilder.parseMinutes(
      user.preferences['studyStartMinutes'],
      fallback: 540,
    );

    final end = SchedulingInputBuilder.parseMinutes(
      user.preferences['studyEndMinutes'],
      fallback: 1020,
    );

    final startTime = TimeOfDay(
      hour: start ~/ 60,
      minute: start % 60,
    ).format(context);

    final endTime = TimeOfDay(
      hour: end ~/ 60,
      minute: end % 60,
    ).format(context);

    final pending = assignments
        .where((assignment) => !assignment.isCompleted)
        .toList();

    final totalMinutes = pending.fold<int>(
      0,
      (total, assignment) => total + assignment.estimatedMinutes,
    );

    final acceptedSessions = sessions
        .where(
          (session) =>
              !session.isCancelled &&
              session.endAt.isAfter(DateTime.now()) &&
              session.responseFor(user.uid) == 'accepted',
        )
        .length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your Study Information',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.assignment_outlined),
              title: Text('${pending.length} pending assignments'),
              subtitle: Text(
                '${_formatMinutes(totalMinutes)} estimated workload',
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_month_outlined),
              title: const Text('Available Study Days'),
              subtitle: Text(
                days.isEmpty
                    ? 'No available days configured'
                    : SchedulingInputBuilder.weekdays
                          .where(days.contains)
                          .join(', '),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule),
              title: const Text('Daily Availability'),
              subtitle: Text('$startTime – $endTime'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.groups_outlined),
              title: Text('$acceptedSessions upcoming accepted sessions'),
              subtitle: const Text(
                'Accepted sessions are excluded from study time.',
              ),
            ),
            if (days.isEmpty || start >= end)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Your availability is empty or invalid. '
                  'Update your availability in My Profile.',
                ),
              ),
            const Divider(),
            const Text(
              'You can update your available days and study '
              'hours from My Profile.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _settingsCard(
    BuildContext context,
    PlannerState planner,
    PlannerController controller,
    VoidCallback? onGenerate,
  ) {
    final settings = planner.settings;
    final enabled = !planner.isGenerating;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Planning Preferences',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            _settingDropdown(
              label: 'Planning Period',
              value: settings.planningDays,
              options: const [1, 3, 7, 14, 21, 30],
              format: (days) => '$days day(s)',
              onChanged: enabled
                  ? (value) {
                      controller.updateSettings(
                        settings.copyWith(planningDays: value),
                      );
                    }
                  : null,
            ),
            _settingDropdown(
              label: 'Maximum Daily Study Time',
              value: settings.maxStudyMinutesPerDay,
              options: const [60, 120, 180, 240, 360, 480],
              format: _formatMinutes,
              onChanged: enabled
                  ? (value) {
                      controller.updateSettings(
                        settings.copyWith(
                          maxStudyMinutesPerDay: value,
                          preferredBlockMinutes:
                              settings.preferredBlockMinutes > value
                              ? value
                              : settings.preferredBlockMinutes,
                        ),
                      );
                    }
                  : null,
            ),
            _settingDropdown(
              label: 'Preferred Study Block',
              value: settings.preferredBlockMinutes,
              options: [15, 25, 30, 45, 60, 90, 120]
                  .where((minutes) => minutes <= settings.maxStudyMinutesPerDay)
                  .toList(),
              format: (minutes) => '$minutes minutes',
              onChanged: enabled
                  ? (value) {
                      controller.updateSettings(
                        settings.copyWith(preferredBlockMinutes: value),
                      );
                    }
                  : null,
            ),
            _settingDropdown(
              label: 'Recovery Break',
              value: settings.breakMinutes,
              options: const [0, 5, 10, 15, 20, 30],
              format: (minutes) =>
                  minutes == 0 ? 'No break' : '$minutes minutes',
              onChanged: enabled
                  ? (value) {
                      controller.updateSettings(
                        settings.copyWith(breakMinutes: value),
                      );
                    }
                  : null,
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              key: const Key('generate_study_plan_button'),
              onPressed: enabled && settings.isValid ? onGenerate : null,
              icon: planner.isGenerating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(
                planner.isGenerating
                    ? 'Generating...'
                    : planner.hasResult
                    ? 'Regenerate Study Plan'
                    : 'Generate Study Plan',
              ),
            ),
            TextButton(
              onPressed: enabled ? controller.reset : null,
              child: const Text('Reset Preferences'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults(
    BuildContext context,
    PlannerState planner,
    PlannerController controller,
  ) {
    final result = planner.result;
    final plan = planner.selectedPlan;
    final metrics = planner.selectedMetrics;

    if (result == null || plan == null || metrics == null) {
      return const SizedBox.shrink();
    }

    final localizations = MaterialLocalizations.of(context);

    final generatedAt = plan.generatedAt.toLocal();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Generated Study Plan',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(
          'Generated ${localizations.formatMediumDate(generatedAt)} '
          'at ${TimeOfDay.fromDateTime(generatedAt).format(context)}',
        ),
        const SizedBox(height: 8),
        const Text(
          'This plan is a snapshot of your assignments and '
          'availability. Regenerate it after making changes.',
        ),
        const SizedBox(height: 16),
        SegmentedButton<SchedulingStrategy>(
          segments: const [
            ButtonSegment(
              value: SchedulingStrategy.intelligent,
              label: Text('Intelligent'),
              icon: Icon(Icons.auto_awesome),
            ),
            ButtonSegment(
              value: SchedulingStrategy.deadlineFirst,
              label: Text('Baseline'),
              icon: Icon(Icons.schedule),
            ),
          ],
          selected: {planner.selectedStrategy},
          onSelectionChanged: (selection) {
            controller.selectStrategy(selection.first);
          },
        ),
        const SizedBox(height: 16),
        PlannerMetricsCard(metrics: metrics),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('save_study_plan_button'),
          onPressed:
              _isSavingPlan ||
                  !metrics.isFeasible ||
                  plan.totalAssignments == 0 ||
                  _savedPlans.contains(plan)
              ? null
              : () => _saveStudyPlan(planner),
          icon: _isSavingPlan
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  _savedPlans.contains(plan)
                      ? Icons.check
                      : Icons.bookmark_add_outlined,
                ),
          label: Text(
            _isSavingPlan
                ? 'Saving Study Plan...'
                : _savedPlans.contains(plan)
                ? 'Study Plan Saved'
                : 'Save Study Plan',
          ),
        ),
        const SizedBox(height: 16),
        if (metrics.isFeasible)
          PlannerScheduleCard(plan: plan)
        else
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'The schedule did not pass constraint evaluation. '
                'Its study blocks are hidden to avoid presenting '
                'an invalid recommendation.',
              ),
            ),
          ),
        const SizedBox(height: 16),
        PlannerComparisonCard(result: result),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: controller.clearResult,
          icon: const Icon(Icons.clear),
          label: const Text('Clear Generated Plan'),
        ),
      ],
    );
  }

  Widget _buildPlanner(BuildContext context, AppUser user) {
    final assignments = ref.watch(assignmentsProvider);
    final sessions = ref.watch(calendarSessionsProvider);

    final planner = ref.watch(plannerProvider(user.uid));
    final controller = ref.read(plannerProvider(user.uid).notifier);

    final assignmentData = assignments.asData?.value;
    final sessionData = sessions.asData?.value;

    final isReady = assignmentData != null && sessionData != null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      color: Theme.of(context).colorScheme.primary,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Personalized Study Planning',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Generate an explainable study schedule based '
                  'on your deadlines, assignment difficulty, '
                  'prerequisites and available study time.',
                ),
                const SizedBox(height: 8),
                const Text(
                  'Scheduling runs on your device without '
                  'sending information to external AI providers.',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (assignments.isLoading || sessions.isLoading)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  LinearProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Loading assignments and study sessions...'),
                ],
              ),
            ),
          ),
        if (assignments.hasError || sessions.hasError)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.error_outline, size: 40),
                  const SizedBox(height: 12),
                  const Text(
                    'Unable to load all scheduling information. '
                    'Please retry before generating a plan.',
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: () {
                      ref.invalidate(assignmentsProvider);
                      ref.invalidate(calendarSessionsProvider);
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        if (assignmentData != null && sessionData != null)
          _availabilityCard(context, user, assignmentData, sessionData),
        const SizedBox(height: 12),
        _settingsCard(
          context,
          planner,
          controller,
          isReady
              ? () {
                  final currentUser = ref.read(authStateProvider).asData?.value;

                  if (currentUser?.uid != user.uid) {
                    _showMessage('Your account has changed. Please try again.');
                    return;
                  }

                  controller.generate(
                    user: user,
                    assignments: assignmentData,
                    sessions: sessionData,
                    now: DateTime.now(),
                  );

                  final generated = ref.read(plannerProvider(user.uid)).result;

                  if (generated != null) {
                    unawaited(
                      ref
                          .read(analyticsServiceProvider)
                          .studyPlanGenerated(
                            assignmentCount:
                                generated.input.pendingAssignments.length,
                            planningDays: planner.settings.planningDays,
                            isFeasible: generated.intelligentMetrics.isFeasible,
                          ),
                    );
                  }
                }
              : null,
        ),
        if (planner.error != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                planner.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
        if (planner.hasResult) ...[
          const SizedBox(height: 24),
          _buildResults(context, planner, controller),
        ],
        if (!planner.hasResult && !planner.isGenerating)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(Icons.event_note_outlined, size: 56),
                SizedBox(height: 12),
                Text(
                  'Your generated study schedule will appear here.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        const Text(
          'Study plans are advisory and depend on the accuracy '
          'of your estimated workload and availability.',
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);

    return profile.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Unable to load your study profile.'),
            TextButton(
              onPressed: () {
                ref.invalidate(userProfileProvider);
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
      data: (user) {
        if (user == null) {
          return const Center(
            child: Text('Sign in to use the AI Study Planner.'),
          );
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('saved_study_plans_button'),
                  onPressed: _openSavedPlans,
                  icon: const Icon(Icons.bookmarks_outlined),
                  label: const Text('Saved Study Plans'),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      label: Text('Study Plan'),
                      icon: Icon(Icons.auto_awesome),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text('Assignments'),
                      icon: Icon(Icons.assignment_outlined),
                    ),
                  ],
                  selected: {_showAssignments},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _showAssignments = selection.first;
                    });
                  },
                ),
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _showAssignments ? 1 : 0,
                children: [
                  _buildPlanner(context, user),
                  AssignmentsScreen(key: ValueKey('assignments_${user.uid}')),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
