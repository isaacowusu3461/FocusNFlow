
import 'study_assignment.dart';

// Represents an available or occupied period of time.
class StudyTimeWindow {
  final DateTime start;
  final DateTime end;

  StudyTimeWindow({
    required this.start,
    required this.end,
  }) {
    if (!end.isAfter(start)) {
      throw ArgumentError(
        'The end time must be after the start time.',
      );
    }
  }

  int get durationMinutes {
    return end.difference(start).inMinutes;
  }

  bool overlaps(StudyTimeWindow other) {
    return start.isBefore(other.end) &&
        end.isAfter(other.start);
  }

  bool contains(DateTime time) {
    return !time.isBefore(start) && time.isBefore(end);
  }

  bool containsWindow(StudyTimeWindow other) {
    return !other.start.isBefore(start) &&
        !other.end.isAfter(end);
  }

  StudyTimeWindow? intersection(
    StudyTimeWindow other,
  ) {
    final intersectionStart =
        start.isAfter(other.start) ? start : other.start;

    final intersectionEnd =
        end.isBefore(other.end) ? end : other.end;

    if (!intersectionEnd.isAfter(intersectionStart)) {
      return null;
    }

    return StudyTimeWindow(
      start: intersectionStart,
      end: intersectionEnd,
    );
  }
}

class SchedulingInput {
  final List<StudyAssignment> assignments;
  final List<StudyTimeWindow> availableWindows;
  final List<StudyTimeWindow> occupiedWindows;

  final DateTime planningStart;
  final DateTime planningEnd;

  final int maxStudyMinutesPerDay;
  final int preferredBlockMinutes;
  final int minimumBlockMinutes;
  final int breakMinutes;

  SchedulingInput({
    required List<StudyAssignment> assignments,
    required List<StudyTimeWindow> availableWindows,
    required this.planningStart,
    required this.planningEnd,
    List<StudyTimeWindow> occupiedWindows = const [],
    this.maxStudyMinutesPerDay = 240,
    this.preferredBlockMinutes = 60,
    this.minimumBlockMinutes = 15,
    this.breakMinutes = 10,
  })  : assignments = List.unmodifiable(assignments),
        availableWindows =
            List.unmodifiable(availableWindows),
        occupiedWindows =
            List.unmodifiable(occupiedWindows) {
    if (!planningEnd.isAfter(planningStart)) {
      throw ArgumentError(
        'The planning end must be after the start.',
      );
    }

    if (planningEnd.difference(planningStart) >
        const Duration(days: 30)) {
      throw ArgumentError(
        'The planning period cannot exceed 30 days.',
      );
    }

    if (maxStudyMinutesPerDay < 15 ||
        maxStudyMinutesPerDay > 720) {
      throw ArgumentError(
        'Daily study time must be between 15 and 720 minutes.',
      );
    }

    if (minimumBlockMinutes < 5 ||
        minimumBlockMinutes > 60) {
      throw ArgumentError(
        'Minimum block duration must be between 5 and 60 minutes.',
      );
    }

    if (preferredBlockMinutes < minimumBlockMinutes ||
        preferredBlockMinutes > 180 ||
        preferredBlockMinutes > maxStudyMinutesPerDay) {
      throw ArgumentError(
        'Invalid preferred study block duration.',
      );
    }

    if (breakMinutes < 0 || breakMinutes > 60) {
      throw ArgumentError(
        'Break duration must be between 0 and 60 minutes.',
      );
    }

    final ids = assignments.map((item) => item.id).toList();

    if (ids.any((id) => id.trim().isEmpty) ||
        ids.toSet().length != ids.length) {
      throw ArgumentError(
        'Assignments must have unique, non-empty identifiers.',
      );
    }
  }

  List<StudyAssignment> get pendingAssignments {
    return assignments
        .where((assignment) => !assignment.isCompleted)
        .toList();
  }

  int get totalRequiredMinutes {
    return pendingAssignments.fold(
      0,
      (total, assignment) =>
          total + assignment.estimatedMinutes,
    );
  }

  StudyTimeWindow get planningWindow {
    return StudyTimeWindow(
      start: planningStart,
      end: planningEnd,
    );
  }
}
