import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/focus_timer.dart';
import 'package:focusnflow/services/focus_timer_service.dart';

void main() {
  final start = DateTime(2026, 12, 11, 10);

  FocusTimer makeTimer({
    String status = 'running',
    int duration = 1500,
    int remaining = 1500,
    DateTime? startedAt,
  }) {
    return FocusTimer(
      controllerId: 'student-a',
      durationSeconds: duration,
      remainingSeconds: remaining,
      status: status,
      startedAt: startedAt ?? start,
      revision: 1,
    );
  }

  group('Timer initialization', () {
    test('Default duration is 25 minutes', () {
      expect(FocusTimer.initial().durationSeconds, 1500);
    });

    test('Initial timer is idle', () {
      expect(FocusTimer.initial().isIdle, isTrue);
    });

    test('Initial remaining time matches duration', () {
      final timer = FocusTimer.initial(durationSeconds: 900);

      expect(timer.remainingSeconds, 900);
    });

    test('Initial revision is zero', () {
      expect(FocusTimer.initial().revision, 0);
    });
  });

  group('Countdown calculations', () {
    test('Running timer starts at full duration', () {
      expect(makeTimer().remainingAt(start), 1500);
    });

    test('One second is subtracted correctly', () {
      expect(
        makeTimer().remainingAt(start.add(const Duration(seconds: 1))),
        1499,
      );
    });

    test('One minute is subtracted correctly', () {
      expect(
        makeTimer().remainingAt(start.add(const Duration(minutes: 1))),
        1440,
      );
    });

    test('Countdown reaches zero', () {
      expect(
        makeTimer().remainingAt(start.add(const Duration(minutes: 25))),
        0,
      );
    });

    test('Countdown never becomes negative', () {
      expect(makeTimer().remainingAt(start.add(const Duration(hours: 1))), 0);
    });

    test('Future start timestamp is handled safely', () {
      expect(
        makeTimer().remainingAt(start.subtract(const Duration(seconds: 5))),
        1500,
      );
    });

    test('Paused timer does not count down', () {
      final timer = makeTimer(status: 'paused', remaining: 600);

      expect(timer.remainingAt(start.add(const Duration(minutes: 10))), 600);
    });

    test('Idle timer does not count down', () {
      final timer = FocusTimer.initial();

      expect(timer.remainingAt(start.add(const Duration(hours: 1))), 1500);
    });

    test('Resumed timer uses saved remaining duration', () {
      final timer = makeTimer(remaining: 600);

      expect(timer.remainingAt(start.add(const Duration(minutes: 2))), 480);
    });

    test('Missing start timestamp is handled safely', () {
      const timer = FocusTimer(
        controllerId: 'student-a',
        durationSeconds: 1500,
        remainingSeconds: 900,
        status: 'running',
      );

      expect(timer.remainingAt(start), 900);
    });
  });

  group('Timer completion and progress', () {
    test('Active timer is not completed', () {
      expect(makeTimer().isCompletedAt(start), isFalse);
    });

    test('Expired timer is completed', () {
      expect(
        makeTimer().isCompletedAt(start.add(const Duration(minutes: 25))),
        isTrue,
      );
    });

    test('Expired timer returns completed status', () {
      expect(
        makeTimer().statusAt(start.add(const Duration(minutes: 25))),
        'completed',
      );
    });

    test('Full timer has progress of one', () {
      expect(makeTimer().progressAt(start), 1.0);
    });

    test('Half timer has progress of one half', () {
      expect(
        makeTimer().progressAt(start.add(const Duration(seconds: 750))),
        0.5,
      );
    });

    test('Completed timer has zero progress', () {
      expect(
        makeTimer().progressAt(start.add(const Duration(minutes: 25))),
        0.0,
      );
    });
  });

  group('Duration validation', () {
    test('Minimum duration is valid', () {
      expect(FocusTimerService.isValidDuration(1), isTrue);
    });

    test('Maximum duration is valid', () {
      expect(FocusTimerService.isValidDuration(120), isTrue);
    });

    test('Zero duration is rejected', () {
      expect(FocusTimerService.isValidDuration(0), isFalse);
    });

    test('Duration above maximum is rejected', () {
      expect(FocusTimerService.isValidDuration(121), isFalse);
    });
  });

  group('Timer formatting', () {
    test('25 minutes is formatted correctly', () {
      expect(FocusTimer.formatSeconds(1500), '25:00');
    });

    test('Single digit seconds are padded', () {
      expect(FocusTimer.formatSeconds(65), '01:05');
    });

    test('Zero seconds is formatted correctly', () {
      expect(FocusTimer.formatSeconds(0), '00:00');
    });
  });

  group('Controller permissions', () {
    test('Timer organizer can control timer', () {
      expect(
        makeTimer().canControl(userId: 'student-a', ownerId: 'student-b'),
        isTrue,
      );
    });

    test('Group owner can control timer', () {
      expect(
        makeTimer().canControl(userId: 'student-b', ownerId: 'student-b'),
        isTrue,
      );
    });

    test('Ordinary participant cannot control timer', () {
      expect(
        makeTimer().canControl(userId: 'student-c', ownerId: 'student-b'),
        isFalse,
      );
    });
  });
}
