import 'package:flutter_test/flutter_test.dart';
import 'package:focusnflow/models/app_user.dart';
import 'package:focusnflow/models/study_assignment.dart';
import 'package:focusnflow/models/study_session.dart';
import 'package:focusnflow/services/scheduling_input_builder.dart';

void main() {
  const builder = SchedulingInputBuilder();

  final monday = DateTime(2026, 12, 14, 8);
  final tuesday = DateTime(2026, 12, 15);

  AppUser user({Map<String, dynamic> preferences = const {}}) {
    return AppUser(
      uid: 'student-1',
      displayName: 'Test Student',
      email: 'student@example.com',
      courses: const ['CSC 6370'],
      preferences: preferences,
    );
  }

  StudySession session({
    String response = 'accepted',
    String status = 'active',
    DateTime? start,
    DateTime? end,
  }) {
    return StudySession(
      id: 'session-1',
      groupId: 'group-1',
      title: 'Study Session',
      description: '',
      location: 'Library',
      organizerId: 'student-2',
      organizerName: 'Test Organizer',
      status: status,
      startAt: start ?? DateTime(2026, 12, 14, 10),
      endAt: end ?? DateTime(2026, 12, 14, 11),
      responses: {'student-1': response, 'student-2': 'accepted'},
      revision: 1,
    );
  }

  test('T1: Uses default weekdays when preferences are missing', () {
    expect(SchedulingInputBuilder.parseAvailableDays(null), {
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
    });
  });

  test('T2: Preserves explicitly empty availability', () {
    expect(SchedulingInputBuilder.parseAvailableDays([]), isEmpty);
  });

  test('T3: Removes invalid weekday names', () {
    expect(
      SchedulingInputBuilder.parseAvailableDays([
        'Monday',
        'Invalid',
        'Wednesday',
        123,
      ]),
      {'Monday', 'Wednesday'},
    );
  });

  test('T4: Removes duplicate weekdays', () {
    expect(SchedulingInputBuilder.parseAvailableDays(['Monday', 'Monday']), {
      'Monday',
    });
  });

  test('T5: Handles invalid availability preference types', () {
    expect(SchedulingInputBuilder.parseAvailableDays('Monday'), isEmpty);
  });

  test('T6: Parses valid minute preferences', () {
    expect(SchedulingInputBuilder.parseMinutes(600, fallback: 540), 600);
  });

  test('T7: Uses fallback for invalid minute preferences', () {
    expect(SchedulingInputBuilder.parseMinutes(-1, fallback: 540), 540);
  });

  test('T8: Generates availability for selected weekdays', () {
    final windows = SchedulingInputBuilder.buildAvailability(
      start: monday,
      end: tuesday,
      availableDays: {'Monday'},
      startMinutes: 540,
      endMinutes: 720,
    );

    expect(windows.length, 1);
    expect(windows.single.durationMinutes, 180);
  });

  test('T9: Excludes unavailable weekdays', () {
    final windows = SchedulingInputBuilder.buildAvailability(
      start: monday,
      end: tuesday,
      availableDays: {'Tuesday'},
      startMinutes: 540,
      endMinutes: 720,
    );

    expect(windows, isEmpty);
  });

  test('T10: Clips availability to the current time', () {
    final windows = SchedulingInputBuilder.buildAvailability(
      start: DateTime(2026, 12, 14, 10),
      end: tuesday,
      availableDays: {'Monday'},
      startMinutes: 540,
      endMinutes: 720,
    );

    expect(windows.single.durationMinutes, 120);
  });

  test('T11: Rejects invalid availability ranges', () {
    final windows = SchedulingInputBuilder.buildAvailability(
      start: monday,
      end: tuesday,
      availableDays: {'Monday'},
      startMinutes: 720,
      endMinutes: 540,
    );

    expect(windows, isEmpty);
  });

  test('T12: Includes accepted study sessions', () {
    final windows = SchedulingInputBuilder.buildOccupiedWindows(
      sessions: [session()],
      userId: 'student-1',
      start: monday,
      end: tuesday,
    );

    expect(windows.single.durationMinutes, 60);
  });

  test('T13: Excludes declined study sessions', () {
    final windows = SchedulingInputBuilder.buildOccupiedWindows(
      sessions: [session(response: 'declined')],
      userId: 'student-1',
      start: monday,
      end: tuesday,
    );

    expect(windows, isEmpty);
  });

  test('T14: Excludes pending study sessions', () {
    final windows = SchedulingInputBuilder.buildOccupiedWindows(
      sessions: [session(response: 'pending')],
      userId: 'student-1',
      start: monday,
      end: tuesday,
    );

    expect(windows, isEmpty);
  });

  test('T15: Excludes cancelled study sessions', () {
    final windows = SchedulingInputBuilder.buildOccupiedWindows(
      sessions: [session(status: 'cancelled')],
      userId: 'student-1',
      start: monday,
      end: tuesday,
    );

    expect(windows, isEmpty);
  });

  test('T16: Excludes sessions outside the planning horizon', () {
    final windows = SchedulingInputBuilder.buildOccupiedWindows(
      sessions: [
        session(
          start: DateTime(2026, 12, 16, 10),
          end: DateTime(2026, 12, 16, 11),
        ),
      ],
      userId: 'student-1',
      start: monday,
      end: tuesday,
    );

    expect(windows, isEmpty);
  });

  test('T17: Builds scheduling input using profile preferences', () {
    final input = builder.build(
      user: user(
        preferences: {
          'availableDays': ['Monday'],
          'studyStartMinutes': 600,
          'studyEndMinutes': 720,
        },
      ),
      assignments: [],
      sessions: [],
      now: monday,
      planningDays: 1,
    );

    expect(input.availableWindows.single.durationMinutes, 120);
  });

  test('T18: Includes assignment workload in scheduling input', () {
    final input = builder.build(
      user: user(),
      assignments: [
        StudyAssignment(
          id: 'a',
          title: 'React Project',
          courseCode: 'CSC 6370',
          deadline: tuesday,
          estimatedMinutes: 120,
        ),
      ],
      sessions: [],
      now: monday,
      planningDays: 1,
    );

    expect(input.totalRequiredMinutes, 120);
  });

  test('T19: Preserves scheduling configuration', () {
    final input = builder.build(
      user: user(),
      assignments: [],
      sessions: [],
      now: monday,
      planningDays: 1,
      maxStudyMinutesPerDay: 180,
      preferredBlockMinutes: 45,
      breakMinutes: 15,
    );

    expect(input.maxStudyMinutesPerDay, 180);
    expect(input.preferredBlockMinutes, 45);
    expect(input.breakMinutes, 15);
  });

  test('T20: Rejects an invalid planning horizon', () {
    expect(
      () => builder.build(
        user: user(),
        assignments: [],
        sessions: [],
        now: monday,
        planningDays: 0,
      ),
      throwsArgumentError,
    );
  });
}
