import 'analytics_provider.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/focus_timer.dart';
import '../services/focus_timer_service.dart';
import 'auth_provider.dart';
import 'group_provider.dart';

final focusTimerServiceProvider = Provider<FocusTimerService>((ref) {
  return FocusTimerService();
});

final sharedFocusTimerProvider = StreamProvider.autoDispose
    .family<FocusTimer?, String>((ref, groupId) {
      final user = ref.watch(authStateProvider).asData?.value;

      final group = ref.watch(studyGroupProvider(groupId)).asData?.value;

      if (user == null || group == null || !group.isMember(user.uid)) {
        return Stream.value(null);
      }

      return ref.watch(focusTimerServiceProvider).watchTimer(groupId);
    });

final focusClockProvider = StreamProvider.autoDispose<DateTime>((ref) async* {
  yield DateTime.now();

  yield* Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now());
});

class IndividualFocusController extends Notifier<FocusTimer> {
  @override
  FocusTimer build() {
    // Reset individual state when the authenticated user changes.
    ref.watch(authStateProvider);

    return FocusTimer.initial();
  }

  void setDuration(int minutes) {
    if (!FocusTimerService.isValidDuration(minutes)) {
      return;
    }

    if (state.isRunning || state.isPaused) return;

    state = FocusTimer.initial(durationSeconds: minutes * 60);
  }

  void start() {
    if (!state.isIdle) return;

    state = FocusTimer(
      controllerId: '',
      durationSeconds: state.durationSeconds,
      remainingSeconds: state.durationSeconds,
      status: 'running',
      startedAt: DateTime.now(),
    );

    unawaited(
      ref
          .read(analyticsServiceProvider)
          .focusTimerStarted(
            durationMinutes: state.durationSeconds ~/ 60,
            timerMode: 'individual',
          ),
    );
  }

  void pause() {
    if (!state.isRunning) return;

    final remaining = state.remainingAt(DateTime.now());

    if (remaining <= 0) return;

    state = FocusTimer(
      controllerId: '',
      durationSeconds: state.durationSeconds,
      remainingSeconds: remaining,
      status: 'paused',
    );
  }

  void resume() {
    if (!state.isPaused || state.remainingSeconds <= 0) {
      return;
    }

    state = FocusTimer(
      controllerId: '',
      durationSeconds: state.durationSeconds,
      remainingSeconds: state.remainingSeconds,
      status: 'running',
      startedAt: DateTime.now(),
    );
  }

  void reset() {
    state = FocusTimer.initial(durationSeconds: state.durationSeconds);
  }
}

final individualFocusTimerProvider =
    NotifierProvider<IndividualFocusController, FocusTimer>(
      IndividualFocusController.new,
    );
