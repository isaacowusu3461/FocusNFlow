import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/study_session.dart';
import 'package:focusnflow/services/session_service.dart';

void main() {
  final now = DateTime(2026, 12, 10, 9);
  final start = DateTime(2026, 12, 12, 14);
  final end = DateTime(2026, 12, 12, 15);

  StudySession makeSession({
    String id = 'session-a',
    String groupId = 'group-a',
    DateTime? startAt,
    DateTime? endAt,
    String status = 'active',
    Map<String, String> responses = const {
      'student-a': 'accepted',
      'student-b': 'pending',
    },
  }) {
    return StudySession(
      id: id,
      groupId: groupId,
      title: 'Final Project Review',
      description: 'Review the Flutter project.',
      location: 'University Library',
      organizerId: 'student-a',
      organizerName: 'Test Student',
      startAt: startAt ?? start,
      endAt: endAt ?? end,
      responses: responses,
      status: status,
    );
  }

  group('Title validation', () {
    test('Valid title is accepted', () {
      expect(SessionService.validateTitle('Project Review'), isNull);
    });

    test('Short title is rejected', () {
      expect(SessionService.validateTitle('AB'), isNotNull);
    });

    test('Long title is rejected', () {
      expect(
        SessionService.validateTitle(List.filled(81, 'a').join()),
        isNotNull,
      );
    });
  });

  group('Description validation', () {
    test('Empty description is accepted', () {
      expect(SessionService.validateDescription(''), isNull);
    });

    test('Long description is rejected', () {
      expect(
        SessionService.validateDescription(List.filled(501, 'a').join()),
        isNotNull,
      );
    });
  });

  group('Location validation', () {
    test('Valid location is accepted', () {
      expect(SessionService.validateLocation('University Library'), isNull);
    });

    test('Empty location is rejected', () {
      expect(SessionService.validateLocation(''), isNotNull);
    });

    test('Long location is rejected', () {
      expect(
        SessionService.validateLocation(List.filled(121, 'a').join()),
        isNotNull,
      );
    });
  });

  group('Schedule validation', () {
    test('Valid future schedule is accepted', () {
      expect(
        SessionService.validateSchedule(startAt: start, endAt: end, now: now),
        isNull,
      );
    });

    test('Past session is rejected', () {
      expect(
        SessionService.validateSchedule(
          startAt: now.subtract(const Duration(hours: 2)),
          endAt: now.subtract(const Duration(hours: 1)),
          now: now,
        ),
        isNotNull,
      );
    });

    test('End before start is rejected', () {
      expect(
        SessionService.validateSchedule(
          startAt: start,
          endAt: start.subtract(const Duration(minutes: 30)),
          now: now,
        ),
        isNotNull,
      );
    });

    test('Equal start and end are rejected', () {
      expect(
        SessionService.validateSchedule(startAt: start, endAt: start, now: now),
        isNotNull,
      );
    });

    test('Session shorter than 15 minutes is rejected', () {
      expect(
        SessionService.validateSchedule(
          startAt: start,
          endAt: start.add(const Duration(minutes: 10)),
          now: now,
        ),
        isNotNull,
      );
    });

    test('Session longer than eight hours is rejected', () {
      expect(
        SessionService.validateSchedule(
          startAt: start,
          endAt: start.add(const Duration(hours: 9)),
          now: now,
        ),
        isNotNull,
      );
    });
  });

  group('Conflict detection', () {
    test('Overlapping accepted sessions conflict', () {
      expect(
        SessionService.hasConflict(
          startAt: start.add(const Duration(minutes: 30)),
          endAt: end.add(const Duration(minutes: 30)),
          sessions: [makeSession()],
          userId: 'student-a',
        ),
        isTrue,
      );
    });

    test('Back-to-back sessions do not conflict', () {
      expect(
        SessionService.hasConflict(
          startAt: end,
          endAt: end.add(const Duration(hours: 1)),
          sessions: [makeSession()],
          userId: 'student-a',
        ),
        isFalse,
      );
    });

    test('Separate sessions do not conflict', () {
      expect(
        SessionService.hasConflict(
          startAt: end.add(const Duration(hours: 1)),
          endAt: end.add(const Duration(hours: 2)),
          sessions: [makeSession()],
          userId: 'student-a',
        ),
        isFalse,
      );
    });

    test('Pending sessions do not block acceptance', () {
      expect(
        SessionService.hasConflict(
          startAt: start,
          endAt: end,
          sessions: [makeSession()],
          userId: 'student-b',
        ),
        isFalse,
      );
    });

    test('Cancelled sessions do not cause conflicts', () {
      expect(
        SessionService.hasConflict(
          startAt: start,
          endAt: end,
          sessions: [makeSession(status: 'cancelled')],
          userId: 'student-a',
        ),
        isFalse,
      );
    });

    test('Current session is excluded during revision', () {
      expect(
        SessionService.hasConflict(
          startAt: start,
          endAt: end,
          sessions: [makeSession()],
          userId: 'student-a',
          excludedSessionId: 'session-a',
          excludedGroupId: 'group-a',
        ),
        isFalse,
      );
    });
  });

  group('Response management', () {
    test('Organizer starts as accepted', () {
      final responses = SessionService.initialResponses([
        'student-a',
        'student-b',
      ], 'student-a');

      expect(responses['student-a'], 'accepted');
    });

    test('Other members start as pending', () {
      final responses = SessionService.initialResponses([
        'student-a',
        'student-b',
        'student-c',
      ], 'student-a');

      expect(responses['student-b'], 'pending');
      expect(responses['student-c'], 'pending');
    });

    test('Accept and decline are valid responses', () {
      expect(SessionService.isValidResponse('accepted'), isTrue);

      expect(SessionService.isValidResponse('declined'), isTrue);

      expect(SessionService.isValidResponse('invalid'), isFalse);
    });

    test('Missing member response defaults to pending', () {
      expect(makeSession().responseFor('new-student'), 'pending');
    });
  });

  group('Availability checking', () {
    final preferences = <String, dynamic>{
      'availableDays': ['Saturday'],
      'studyStartMinutes': 540,
      'studyEndMinutes': 1020,
    };

    test('Session within availability is accepted', () {
      expect(
        SessionService.fitsAvailability(
          startAt: start,
          endAt: end,
          preferences: preferences,
        ),
        isTrue,
      );
    });

    test('Unavailable weekday is detected', () {
      expect(
        SessionService.fitsAvailability(
          startAt: start.add(const Duration(days: 1)),
          endAt: end.add(const Duration(days: 1)),
          preferences: preferences,
        ),
        isFalse,
      );
    });

    test('Session outside available hours is detected', () {
      expect(
        SessionService.fitsAvailability(
          startAt: DateTime(2026, 12, 12, 18),
          endAt: DateTime(2026, 12, 12, 19),
          preferences: preferences,
        ),
        isFalse,
      );
    });

    test('Unset availability does not block sessions', () {
      expect(
        SessionService.fitsAvailability(
          startAt: start,
          endAt: end,
          preferences: {},
        ),
        isTrue,
      );
    });
  });

  group('Session ordering and cancellation', () {
    test('Sessions are ordered by start time', () {
      final sessions = [
        makeSession(
          id: 'later',
          startAt: start.add(const Duration(hours: 2)),
          endAt: end.add(const Duration(hours: 2)),
        ),
        makeSession(id: 'earlier'),
      ];

      sessions.sort(StudySession.compare);

      expect(sessions.first.id, 'earlier');
      expect(sessions.last.id, 'later');
    });

    test('Cancelled session status is recognized', () {
      final session = makeSession(status: 'cancelled');

      expect(session.isCancelled, isTrue);
      expect(session.duration.inMinutes, 60);
    });
  });
}
