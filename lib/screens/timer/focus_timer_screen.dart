import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/auth_provider.dart';
import '../../providers/focus_timer_provider.dart';
import '../../providers/group_provider.dart';
import '../../services/group_service.dart';
import '../../widgets/focus_countdown.dart';
import '../../widgets/focus_duration_selector.dart';
import 'shared_focus_timer_screen.dart';

class FocusTimerScreen extends ConsumerStatefulWidget {
  const FocusTimerScreen({super.key});

  @override
  ConsumerState<FocusTimerScreen> createState() => _FocusTimerScreenState();
}

class _FocusTimerScreenState extends ConsumerState<FocusTimerScreen> {
  bool _sharedMode = false;

  Widget _buildIndividualTimer() {
    final timer = ref.watch(individualFocusTimerProvider);

    final controller = ref.read(individualFocusTimerProvider.notifier);

    final now = ref.watch(focusClockProvider).asData?.value ?? DateTime.now();

    final completed = timer.isCompletedAt(now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Individual Focus Session',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Set aside distractions and concentrate '
          'on your academic goals.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),
        FocusCountdown(timer: timer, now: now),
        FocusDurationSelector(
          selectedMinutes: timer.durationSeconds ~/ 60,
          enabled: timer.isIdle,
          onChanged: controller.setDuration,
        ),
        const SizedBox(height: 24),
        if (timer.isIdle)
          FilledButton.icon(
            onPressed: controller.start,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Start Focus Session'),
          )
        else if (timer.isRunning && !completed)
          FilledButton.icon(
            onPressed: controller.pause,
            icon: const Icon(Icons.pause),
            label: const Text('Pause'),
          )
        else if (timer.isPaused && !completed)
          FilledButton.icon(
            onPressed: controller.resume,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Resume'),
          ),
        if (!timer.isIdle) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: controller.reset,
            icon: const Icon(Icons.restart_alt),
            label: const Text('Reset'),
          ),
        ],
        const SizedBox(height: 20),
        const Card(
          elevation: 0,
          child: ListTile(
            leading: Icon(Icons.lightbulb_outline),
            title: Text('Study Tip'),
            subtitle: Text(
              'Try a 25-minute focus session followed '
              'by a short five-minute break.',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSharedGroups() {
    final user = ref.watch(authStateProvider).asData?.value;

    final groupsState = ref.watch(studyGroupsProvider);

    if (user == null) {
      return const Center(child: Text('Please sign in.'));
    }

    return groupsState.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => Column(
        children: [
          Text(GroupService.errorMessage(error), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              ref.invalidate(studyGroupsProvider);
            },
            child: const Text('Retry'),
          ),
        ],
      ),
      data: (groups) {
        final myGroups = groups
            .where((group) => group.isMember(user.uid))
            .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Study Together',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Select a study group to start or '
              'join a synchronized focus session.',
            ),
            const SizedBox(height: 20),
            if (myGroups.isEmpty)
              const Card(
                elevation: 0,
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(Icons.groups_outlined, size: 64),
                      SizedBox(height: 16),
                      Text(
                        'No Study Groups',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Create or join a study group '
                        'to use shared focus sessions.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ...myGroups.map((group) {
              return Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: const CircleAvatar(
                    child: Icon(Icons.timer_outlined),
                  ),
                  title: Text(
                    group.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${group.courseCode}\n'
                    '${group.memberCount} members',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            SharedFocusTimerScreen(groupId: group.id),
                      ),
                    );
                  },
                ),
              );
            }),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const PageStorageKey('focus_timer_scroll'),
      padding: const EdgeInsets.all(20),
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment<bool>(
              value: false,
              label: Text('Individual'),
              icon: Icon(Icons.person_outline),
            ),
            ButtonSegment<bool>(
              value: true,
              label: Text('Shared Group'),
              icon: Icon(Icons.groups_outlined),
            ),
          ],
          selected: {_sharedMode},
          onSelectionChanged: (selection) {
            setState(() {
              _sharedMode = selection.first;
            });
          },
        ),
        const SizedBox(height: 28),
        if (_sharedMode) _buildSharedGroups() else _buildIndividualTimer(),
      ],
    );
  }
}
