import 'dart:math' as math;

import '../models/scheduling_input.dart';
import '../models/study_assignment.dart';
import '../models/study_plan.dart';

class SchedulingEngine {
  const SchedulingEngine();

  StudyPlan generate(
    SchedulingInput input, {
    SchedulingStrategy strategy = SchedulingStrategy.intelligent,
  }) {
    final assignments = {
      for (final assignment in input.assignments) assignment.id: assignment,
    };

    final pending = input.pendingAssignments;

    final remaining = <String, int>{
      for (final assignment in pending)
        assignment.id: math.max(0, assignment.estimatedMinutes),
    };

    final completed = <String>{
      for (final assignment in input.assignments)
        if (assignment.isCompleted) assignment.id,
    };

    final invalid = <String>{};

    for (final assignment in pending) {
      if (!StudyAssignment.isValidTitle(assignment.title) ||
          !StudyAssignment.isValidDuration(assignment.estimatedMinutes) ||
          !StudyAssignment.isValidCourseCode(assignment.courseCode) ||
          !StudyAssignment.isValidPrerequisites(
            assignment.id,
            assignment.prerequisiteIds,
          )) {
        invalid.add(assignment.id);
      }
    }

    final circular = findCircularDependencies(input.assignments);

    final missing = <String>{
      for (final assignment in pending)
        if (assignment.prerequisiteIds.any(
          (id) => !assignments.containsKey(id),
        ))
          assignment.id,
    };

    final windows = buildFreeWindows(input);

    final blocks = <StudyBlock>[];
    final dailyMinutes = <String, int>{};

    DateTime? nextStudyStart;

    for (final window in windows) {
      var cursor = window.start;

      if (nextStudyStart != null && nextStudyStart.isAfter(cursor)) {
        cursor = nextStudyStart;
      }

      while (cursor.isBefore(window.end)) {
        final dayKey = dateKey(cursor);

        final usedToday = dailyMinutes[dayKey] ?? 0;

        final dailyRemaining = input.maxStudyMinutesPerDay - usedToday;

        if (dailyRemaining <= 0) {
          break;
        }

        final candidates = pending.where((assignment) {
          if (invalid.contains(assignment.id) ||
              circular.contains(assignment.id) ||
              missing.contains(assignment.id)) {
            return false;
          }

          final minutes = remaining[assignment.id] ?? 0;

          if (minutes <= 0 || !assignment.deadline.isAfter(cursor)) {
            return false;
          }

          if (!assignment.prerequisiteIds.every(completed.contains)) {
            return false;
          }

          return _calculateBlockMinutes(
                assignment: assignment,
                remainingMinutes: minutes,
                cursor: cursor,
                windowEnd: window.end,
                dailyRemaining: dailyRemaining,
                input: input,
              ) >
              0;
        }).toList();

        if (candidates.isEmpty) {
          break;
        }

        final scores = <String, double>{};

        if (strategy == SchedulingStrategy.intelligent) {
          for (final assignment in candidates) {
            scores[assignment.id] = priorityScore(
              assignment,
              now: cursor,
              remainingMinutes: remaining[assignment.id]!,
              freeWindows: windows,
            );
          }
        }

        candidates.sort((first, second) {
          if (strategy == SchedulingStrategy.intelligent) {
            final result = scores[second.id]!.compareTo(scores[first.id]!);

            if (result != 0) {
              return result;
            }
          }

          return StudyAssignment.compareByDeadline(first, second);
        });

        final selected = candidates.first;

        final blockMinutes = _calculateBlockMinutes(
          assignment: selected,
          remainingMinutes: remaining[selected.id]!,
          cursor: cursor,
          windowEnd: window.end,
          dailyRemaining: dailyRemaining,
          input: input,
        );

        if (blockMinutes <= 0) {
          break;
        }

        final end = cursor.add(Duration(minutes: blockMinutes));

        blocks.add(
          StudyBlock(
            assignmentId: selected.id,
            title: selected.title,
            courseCode: selected.courseCode,
            start: cursor,
            end: end,
            type: StudyBlockType.study,
            explanation: _buildExplanation(
              selected,
              strategy,
              cursor,
              scores[selected.id],
            ),
          ),
        );

        remaining[selected.id] = remaining[selected.id]! - blockMinutes;

        dailyMinutes[dayKey] = usedToday + blockMinutes;

        if (remaining[selected.id] == 0) {
          completed.add(selected.id);
        }

        cursor = end;

        // Reserve recovery time after every study block.
        nextStudyStart = end.add(Duration(minutes: input.breakMinutes));

        final hasRemainingWork = remaining.values.any((minutes) => minutes > 0);

        if (!hasRemainingWork) {
          break;
        }

        if (input.breakMinutes > 0 && cursor.isBefore(window.end)) {
          final breakEnd = nextStudyStart.isBefore(window.end)
              ? nextStudyStart
              : window.end;

          if (breakEnd.isAfter(cursor)) {
            blocks.add(
              StudyBlock(
                assignmentId: '',
                title: 'Study Break',
                courseCode: '',
                start: cursor,
                end: breakEnd,
                type: StudyBlockType.studyBreak,
                explanation: 'Recovery time between study blocks.',
              ),
            );
          }
        }

        cursor = nextStudyStart;
      }
    }

    final unscheduled = <UnscheduledAssignment>[];

    for (final assignment in pending) {
      final minutes = remaining[assignment.id] ?? 0;

      if (minutes == 0 && !invalid.contains(assignment.id)) {
        continue;
      }

      final reason = _determineReason(
        assignment: assignment,
        input: input,
        invalid: invalid,
        circular: circular,
        missing: missing,
        completed: completed,
        windows: windows,
        dailyMinutes: dailyMinutes,
      );

      unscheduled.add(
        UnscheduledAssignment(
          assignmentId: assignment.id,
          title: assignment.title,
          remainingMinutes: minutes,
          reason: reason,
          explanation: _reasonExplanation(reason, minutes),
        ),
      );
    }

    // Remove unnecessary breaks after the final study block.
    while (blocks.isNotEmpty && !blocks.last.isStudyBlock) {
      blocks.removeLast();
    }

    final fullyScheduled = pending
        .where(
          (assignment) =>
              remaining[assignment.id] == 0 && !invalid.contains(assignment.id),
        )
        .length;

    return StudyPlan(
      id:
          '${strategy.name}_'
          '${input.planningStart.microsecondsSinceEpoch}',
      strategy: strategy,
      generatedAt: DateTime.now(),
      planningStart: input.planningStart,
      planningEnd: input.planningEnd,
      blocks: blocks,
      unscheduledAssignments: unscheduled,
      totalRequiredMinutes: pending.fold<int>(
        0,
        (total, assignment) => total + math.max(0, assignment.estimatedMinutes),
      ),
      totalAssignments: pending.length,
      fullyScheduledAssignments: fullyScheduled,
    );
  }

  int _calculateBlockMinutes({
    required StudyAssignment assignment,
    required int remainingMinutes,
    required DateTime cursor,
    required DateTime windowEnd,
    required int dailyRemaining,
    required SchedulingInput input,
  }) {
    final availableMinutes = windowEnd.difference(cursor).inMinutes;

    final deadlineMinutes = assignment.deadline.difference(cursor).inMinutes;

    final maximum = [
      remainingMinutes,
      availableMinutes,
      deadlineMinutes,
      dailyRemaining,
      input.preferredBlockMinutes,
    ].reduce(math.min);

    if (maximum <= 0) {
      return 0;
    }

    // Allow a short final block to finish an assignment.
    if (maximum < input.minimumBlockMinutes && maximum != remainingMinutes) {
      return 0;
    }

    return maximum;
  }

  static String dateKey(DateTime date) {
    final local = date.toLocal();

    return '${local.year}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
  }

  // Higher scores indicate more urgent or constrained work.
  static double priorityScore(
    StudyAssignment assignment, {
    required DateTime now,
    required int remainingMinutes,
    required List<StudyTimeWindow> freeWindows,
  }) {
    final hoursUntilDeadline = math.max(
      0.25,
      assignment.deadline.difference(now).inMinutes / 60,
    );

    final urgency = 48 / hoursUntilDeadline;

    final difficulty = assignment.difficultyWeight * 1.5;

    final workload = math.min(4.0, remainingMinutes / 120);

    var availableMinutes = 0;

    for (final window in freeWindows) {
      final start = window.start.isAfter(now) ? window.start : now;

      final end = window.end.isBefore(assignment.deadline)
          ? window.end
          : assignment.deadline;

      if (end.isAfter(start)) {
        availableMinutes += end.difference(start).inMinutes;
      }
    }

    final flexibility = math.min(
      10.0,
      remainingMinutes / math.max(1, availableMinutes) * 5,
    );

    return urgency + difficulty + workload + flexibility;
  }

  String _buildExplanation(
    StudyAssignment assignment,
    SchedulingStrategy strategy,
    DateTime now,
    double? score,
  ) {
    if (strategy == SchedulingStrategy.deadlineFirst) {
      return 'Selected using the earliest available deadline.';
    }

    final hours = math.max(0, assignment.deadline.difference(now).inHours);

    return 'Priority score: ${score?.toStringAsFixed(2) ?? "0.00"}. '
        'Difficulty: ${assignment.difficultyLabel}. '
        'Deadline in approximately $hours hours. '
        'Remaining workload and available study time considered.';
  }

  // Combine overlapping windows to prevent double counting.
  static List<StudyTimeWindow> mergeWindows(List<StudyTimeWindow> windows) {
    if (windows.isEmpty) {
      return [];
    }

    final sorted = <StudyTimeWindow>[...windows]
      ..sort((a, b) => a.start.compareTo(b.start));

    final merged = <StudyTimeWindow>[];

    var current = sorted.first;

    for (final next in sorted.skip(1)) {
      if (!next.start.isAfter(current.end)) {
        current = StudyTimeWindow(
          start: current.start,
          end: next.end.isAfter(current.end) ? next.end : current.end,
        );
      } else {
        merged.add(current);
        current = next;
      }
    }

    merged.add(current);

    return merged;
  }

  // Remove occupied periods from the available windows.
  static List<StudyTimeWindow> subtractWindows(
    List<StudyTimeWindow> available,
    List<StudyTimeWindow> occupied,
  ) {
    final result = <StudyTimeWindow>[];

    final busyWindows = mergeWindows(occupied);

    for (final window in mergeWindows(available)) {
      var cursor = window.start;

      for (final busy in busyWindows) {
        if (!busy.end.isAfter(cursor)) {
          continue;
        }

        if (!busy.start.isBefore(window.end)) {
          break;
        }

        if (busy.start.isAfter(cursor)) {
          result.add(StudyTimeWindow(start: cursor, end: busy.start));
        }

        if (busy.end.isAfter(cursor)) {
          cursor = busy.end;
        }

        if (!cursor.isBefore(window.end)) {
          break;
        }
      }

      if (cursor.isBefore(window.end)) {
        result.add(StudyTimeWindow(start: cursor, end: window.end));
      }
    }

    return result;
  }

  // Split windows at local midnight for daily workload limits.
  static List<StudyTimeWindow> splitByDay(List<StudyTimeWindow> windows) {
    final result = <StudyTimeWindow>[];

    for (final window in windows) {
      var cursor = window.start.toLocal();
      final end = window.end.toLocal();

      while (cursor.isBefore(end)) {
        final midnight = DateTime(cursor.year, cursor.month, cursor.day + 1);

        final segmentEnd = midnight.isBefore(end) ? midnight : end;

        result.add(StudyTimeWindow(start: cursor, end: segmentEnd));

        cursor = segmentEnd;
      }
    }

    return result;
  }

  static List<StudyTimeWindow> buildFreeWindows(SchedulingInput input) {
    final clipped = <StudyTimeWindow>[];

    for (final window in input.availableWindows) {
      final intersection = window.intersection(input.planningWindow);

      if (intersection != null) {
        clipped.add(intersection);
      }
    }

    final free = subtractWindows(clipped, input.occupiedWindows);

    return splitByDay(free);
  }

  // Detect assignments that are part of a dependency cycle.
  static Set<String> findCircularDependencies(
    List<StudyAssignment> assignments,
  ) {
    final graph = {
      for (final assignment in assignments)
        if (!assignment.isCompleted) assignment.id: assignment.prerequisiteIds,
    };

    final visited = <String>{};
    final active = <String>{};
    final path = <String>[];
    final circular = <String>{};

    void visit(String id) {
      if (active.contains(id)) {
        final index = path.indexOf(id);

        if (index >= 0) {
          circular.addAll(path.sublist(index));
        }

        return;
      }

      if (visited.contains(id) || !graph.containsKey(id)) {
        return;
      }

      active.add(id);
      path.add(id);

      for (final prerequisite in graph[id]!) {
        visit(prerequisite);
      }

      path.removeLast();
      active.remove(id);
      visited.add(id);
    }

    for (final id in graph.keys) {
      visit(id);
    }

    return circular;
  }

  UnscheduledReason _determineReason({
    required StudyAssignment assignment,
    required SchedulingInput input,
    required Set<String> invalid,
    required Set<String> circular,
    required Set<String> missing,
    required Set<String> completed,
    required List<StudyTimeWindow> windows,
    required Map<String, int> dailyMinutes,
  }) {
    if (invalid.contains(assignment.id)) {
      return UnscheduledReason.invalidAssignment;
    }

    if (circular.contains(assignment.id)) {
      return UnscheduledReason.circularDependency;
    }

    if (missing.contains(assignment.id)) {
      return UnscheduledReason.prerequisiteMissing;
    }

    if (!assignment.deadline.isAfter(input.planningStart)) {
      return UnscheduledReason.deadlinePassed;
    }

    if (!assignment.prerequisiteIds.every(completed.contains)) {
      return UnscheduledReason.prerequisiteIncomplete;
    }

    final relevantWindows = windows
        .where((window) => window.start.isBefore(assignment.deadline))
        .toList();

    if (relevantWindows.isNotEmpty &&
        relevantWindows.every(
          (window) =>
              (dailyMinutes[dateKey(window.start)] ?? 0) >=
              input.maxStudyMinutesPerDay,
        )) {
      return UnscheduledReason.dailyLimitReached;
    }

    if (assignment.deadline.isAfter(input.planningEnd)) {
      return UnscheduledReason.outsidePlanningHorizon;
    }

    return UnscheduledReason.insufficientAvailability;
  }

  String _reasonExplanation(UnscheduledReason reason, int remainingMinutes) {
    switch (reason) {
      case UnscheduledReason.deadlinePassed:
        return 'The deadline has already passed. '
            'Review or update the assignment deadline.';

      case UnscheduledReason.insufficientAvailability:
        return '$remainingMinutes minutes could not be scheduled '
            'before the deadline within the available study time.';

      case UnscheduledReason.dailyLimitReached:
        return '$remainingMinutes minutes remain because the '
            'configured daily study limits were reached.';

      case UnscheduledReason.prerequisiteMissing:
        return 'A required prerequisite assignment is missing.';

      case UnscheduledReason.prerequisiteIncomplete:
        return 'Required prerequisite work could not be fully '
            'scheduled before this assignment.';

      case UnscheduledReason.circularDependency:
        return 'The assignment is part of a circular dependency. '
            'Review its prerequisite assignments.';

      case UnscheduledReason.outsidePlanningHorizon:
        return '$remainingMinutes minutes remain outside the '
            'current planning capacity. Extend the planning period.';

      case UnscheduledReason.invalidAssignment:
        return 'The assignment contains invalid scheduling information.';
    }
  }
}
