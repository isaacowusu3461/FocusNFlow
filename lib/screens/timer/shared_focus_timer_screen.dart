import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/focus_timer.dart';
import '../../models/study_group.dart';
import '../../providers/auth_provider.dart';
import '../../providers/focus_timer_provider.dart';
import '../../providers/group_provider.dart';
import '../../services/focus_timer_service.dart';
import '../../widgets/focus_countdown.dart';
import '../../widgets/focus_duration_selector.dart';

class SharedFocusTimerScreen extends ConsumerStatefulWidget {
  final String groupId;

  const SharedFocusTimerScreen({super.key, required this.groupId});

  @override
  ConsumerState<SharedFocusTimerScreen> createState() =>
      _SharedFocusTimerScreenState();
}

class _SharedFocusTimerScreenState
    extends ConsumerState<SharedFocusTimerScreen> {
  int _selectedMinutes = 25;
  bool _isBusy = false;

  Future<void> _performAction(Future<void> Function() action) async {
    if (_isBusy) return;

    setState(() {
      _isBusy = true;
    });

    try {
      await action();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(FocusTimerService.errorMessage(error))),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  Future<void> _reset(FocusTimer timer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Reset Shared Timer'),
          content: const Text(
            'This will reset the focus timer '
            'for every group member.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    final service = ref.read(focusTimerServiceProvider);

    await _performAction(
      () => service.resetTimer(
        groupId: widget.groupId,
        expectedRevision: timer.revision,
      ),
    );
  }

  Widget _buildTimer(StudyGroup group, String userId, FocusTimer? storedTimer) {
    final now = ref.watch(focusClockProvider).asData?.value ?? DateTime.now();

    final timer =
        storedTimer ??
        FocusTimer.initial(durationSeconds: _selectedMinutes * 60);

    final canControl =
        storedTimer == null ||
        timer.canControl(userId: userId, ownerId: group.ownerId);

    final completed = timer.isCompletedAt(now);

    final canSelectDuration = timer.isIdle && canControl && !_isBusy;

    final displayTimer = timer.isIdle && canControl
        ? FocusTimer.initial(durationSeconds: _selectedMinutes * 60)
        : timer;

    final service = ref.read(focusTimerServiceProvider);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          elevation: 0,
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.groups_outlined)),
            title: Text(group.name),
            subtitle: Text(
              '${group.courseCode} • '
              '${group.memberCount} members',
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Shared Focus Session',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Study together using a synchronized timer.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 28),
        FocusCountdown(timer: displayTimer, now: now),
        if (storedTimer != null)
          Center(
            child: Text(
              'Organizer: '
              '${group.memberNames[timer.controllerId] ?? 'Former member'}',
            ),
          ),
        const SizedBox(height: 16),
        if (canControl) ...[
          FocusDurationSelector(
            selectedMinutes: timer.isIdle
                ? _selectedMinutes
                : timer.durationSeconds ~/ 60,
            enabled: canSelectDuration,
            onChanged: (minutes) {
              setState(() {
                _selectedMinutes = minutes;
              });
            },
          ),
          const SizedBox(height: 20),
          if (_isBusy) const LinearProgressIndicator(),
          if (timer.isIdle)
            FilledButton.icon(
              onPressed: _isBusy
                  ? null
                  : () => _performAction(
                      () => service.startTimer(
                        groupId: widget.groupId,
                        durationMinutes: _selectedMinutes,
                        expectedRevision: timer.revision,
                      ),
                    ),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start Focus Session'),
            )
          else if (timer.isRunning && !completed)
            FilledButton.icon(
              onPressed: _isBusy
                  ? null
                  : () => _performAction(
                      () => service.pauseTimer(
                        groupId: widget.groupId,
                        expectedRevision: timer.revision,
                      ),
                    ),
              icon: const Icon(Icons.pause),
              label: const Text('Pause'),
            )
          else if (timer.isPaused && !completed)
            FilledButton.icon(
              onPressed: _isBusy
                  ? null
                  : () => _performAction(
                      () => service.resumeTimer(
                        groupId: widget.groupId,
                        expectedRevision: timer.revision,
                      ),
                    ),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Resume'),
            ),
          if (storedTimer != null && !timer.isIdle) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _isBusy ? null : () => _reset(timer),
              icon: const Icon(Icons.restart_alt),
              label: const Text('Reset'),
            ),
          ],
        ] else
          const Card(
            elevation: 0,
            child: ListTile(
              leading: Icon(Icons.lock_outline),
              title: Text('Participant Mode'),
              subtitle: Text(
                'The timer organizer or group owner '
                'controls this focus session.',
              ),
            ),
          ),
        const SizedBox(height: 20),
        const Card(
          elevation: 0,
          child: ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Synchronization'),
            subtitle: Text(
              'Timer changes synchronize automatically. '
              'An internet connection is required '
              'to change the shared timer.',
            ),
          ),
        ),
      ],
    );
  }

  Widget _accessDenied() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline, size: 64),
            SizedBox(height: 16),
            Text(
              'Timer Access Restricted',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Only current group members can '
              'access the shared focus timer.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).asData?.value;

    final groupState = ref.watch(studyGroupProvider(widget.groupId));

    return Scaffold(
      appBar: AppBar(title: const Text('Shared Focus Timer')),
      body: user == null
          ? _accessDenied()
          : groupState.when(
              skipLoadingOnReload: false,
              skipLoadingOnRefresh: false,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => _accessDenied(),
              data: (group) {
                if (group == null || !group.isMember(user.uid)) {
                  return _accessDenied();
                }

                final timerState = ref.watch(
                  sharedFocusTimerProvider(widget.groupId),
                );

                return timerState.when(
                  skipLoadingOnReload: false,
                  skipLoadingOnRefresh: false,
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, stackTrace) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            FocusTimerService.errorMessage(error),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: () {
                              ref.invalidate(
                                sharedFocusTimerProvider(widget.groupId),
                              );
                            },
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: (timer) => _buildTimer(group, user.uid, timer),
                );
              },
            ),
    );
  }
}
