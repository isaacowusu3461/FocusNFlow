import '../models/app_user.dart';
import '../models/scheduling_input.dart';
import '../models/study_assignment.dart';
import '../models/study_session.dart';

class SchedulingInputBuilder {
  const SchedulingInputBuilder();

  static const weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  SchedulingInput build({
    required AppUser user,
    required List<StudyAssignment> assignments,
    required List<StudySession> sessions,
    required DateTime now,
    int planningDays = 7,
    int maxStudyMinutesPerDay = 240,
    int preferredBlockMinutes = 60,
    int minimumBlockMinutes = 15,
    int breakMinutes = 10,
  }) {
    if (planningDays < 1 || planningDays > 30) {
      throw ArgumentError('Planning days must be between 1 and 30.');
    }

    final start = now.toLocal();

    final end = DateTime(start.year, start.month, start.day + planningDays);

    final preferences = user.preferences;

    final days = parseAvailableDays(preferences['availableDays']);

    final startMinutes = parseMinutes(
      preferences['studyStartMinutes'],
      fallback: 540,
    );

    final endMinutes = parseMinutes(
      preferences['studyEndMinutes'],
      fallback: 1020,
    );

    final availableWindows = buildAvailability(
      start: start,
      end: end,
      availableDays: days,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
    );

    final occupiedWindows = buildOccupiedWindows(
      sessions: sessions,
      userId: user.uid,
      start: start,
      end: end,
    );

    return SchedulingInput(
      assignments: assignments,
      availableWindows: availableWindows,
      occupiedWindows: occupiedWindows,
      planningStart: start,
      planningEnd: end,
      maxStudyMinutesPerDay: maxStudyMinutesPerDay,
      preferredBlockMinutes: preferredBlockMinutes,
      minimumBlockMinutes: minimumBlockMinutes,
      breakMinutes: breakMinutes,
    );
  }

  static Set<String> parseAvailableDays(Object? value) {
    if (value == null) {
      return weekdays.take(5).toSet();
    }

    if (value is! List) {
      return {};
    }

    return value.whereType<String>().where(weekdays.contains).toSet();
  }

  static int parseMinutes(Object? value, {required int fallback}) {
    if (value is int && value >= 0 && value < 1440) {
      return value;
    }

    return fallback;
  }

  static List<StudyTimeWindow> buildAvailability({
    required DateTime start,
    required DateTime end,
    required Set<String> availableDays,
    required int startMinutes,
    required int endMinutes,
  }) {
    if (!end.isAfter(start) ||
        startMinutes < 0 ||
        endMinutes > 1440 ||
        startMinutes >= endMinutes) {
      return [];
    }

    final localStart = start.toLocal();
    final localEnd = end.toLocal();

    var day = DateTime(localStart.year, localStart.month, localStart.day);

    final result = <StudyTimeWindow>[];

    final planningWindow = StudyTimeWindow(start: localStart, end: localEnd);

    while (day.isBefore(localEnd)) {
      final weekday = weekdays[day.weekday - 1];

      if (availableDays.contains(weekday)) {
        final availableStart = DateTime(
          day.year,
          day.month,
          day.day,
          startMinutes ~/ 60,
          startMinutes % 60,
        );

        final availableEnd = DateTime(
          day.year,
          day.month,
          day.day,
          endMinutes ~/ 60,
          endMinutes % 60,
        );

        if (availableEnd.isAfter(availableStart)) {
          final window = StudyTimeWindow(
            start: availableStart,
            end: availableEnd,
          );

          final intersection = window.intersection(planningWindow);

          if (intersection != null) {
            result.add(intersection);
          }
        }
      }

      day = DateTime(day.year, day.month, day.day + 1);
    }

    return result;
  }

  static List<StudyTimeWindow> buildOccupiedWindows({
    required List<StudySession> sessions,
    required String userId,
    required DateTime start,
    required DateTime end,
  }) {
    final result = <StudyTimeWindow>[];

    final planningWindow = StudyTimeWindow(start: start, end: end);

    for (final session in sessions) {
      if (session.isCancelled ||
          session.responseFor(userId) != 'accepted' ||
          !session.endAt.isAfter(session.startAt)) {
        continue;
      }

      final window = StudyTimeWindow(
        start: session.startAt,
        end: session.endAt,
      );

      final intersection = window.intersection(planningWindow);

      if (intersection != null) {
        result.add(intersection);
      }
    }

    return result;
  }
}
