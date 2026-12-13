import 'dart:math' as math;

import '../models/optimization_metrics.dart';
import '../models/scheduling_input.dart';
import '../models/study_assignment.dart';
import '../models/study_plan.dart';

class OptimizationEvaluator {
  const OptimizationEvaluator();

  static const int deadlineRiskWindowMinutes = 1440;

  static DateTime dateOnly(DateTime value) {
    final local = value.toLocal();

    return DateTime(local.year, local.month, local.day);
  }

  static DateTime nextDay(DateTime value) {
    return DateTime(value.year, value.month, value.day + 1);
  }

  static double mean(Iterable<int> values) {
    final items = values.toList();

    if (items.isEmpty) return 0;

    return items.reduce((a, b) => a + b) / items.length;
  }

  static double standardDeviation(Iterable<int> values) {
    final items = values.toList();

    if (items.isEmpty) return 0;

    final average = mean(items);

    final variance =
        items.fold<double>(
          0,
          (sum, value) => sum + math.pow(value - average, 2).toDouble(),
        ) /
        items.length;

    return math.sqrt(variance);
  }

  static int difficultyWeight(AssignmentDifficulty difficulty) {
    switch (difficulty) {
      case AssignmentDifficulty.easy:
        return 1;
      case AssignmentDifficulty.medium:
        return 2;
      case AssignmentDifficulty.hard:
        return 3;
    }
  }

  // Risk increases as completion approaches the deadline.
  // A task completed at least 24 hours early has zero risk.
  static double completionRisk({
    required DateTime deadline,
    required DateTime? completionTime,
    required bool fullyScheduled,
  }) {
    if (!fullyScheduled || completionTime == null) {
      return 1;
    }

    final remainingMinutes =
        deadline.difference(completionTime).inMicroseconds /
        Duration.microsecondsPerMinute;

    if (remainingMinutes <= 0) return 1;

    return (1 - remainingMinutes / deadlineRiskWindowMinutes)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  // Remove occupied periods from an available time window.
  static List<StudyTimeWindow> subtractOccupied(
    StudyTimeWindow available,
    List<StudyTimeWindow> occupied,
  ) {
    var remaining = <StudyTimeWindow>[available];

    for (final busy in occupied) {
      final updated = <StudyTimeWindow>[];

      for (final window in remaining) {
        if (!window.overlaps(busy)) {
          updated.add(window);
          continue;
        }

        if (busy.start.isAfter(window.start)) {
          updated.add(StudyTimeWindow(start: window.start, end: busy.start));
        }

        if (busy.end.isBefore(window.end)) {
          updated.add(StudyTimeWindow(start: busy.end, end: window.end));
        }
      }

      remaining = updated;
    }

    return remaining;
  }

  static Set<DateTime> availableDates(SchedulingInput input) {
    final dates = <DateTime>{};

    for (final window in input.availableWindows) {
      final clipped = window.intersection(input.planningWindow);

      if (clipped == null) continue;

      final freeWindows = subtractOccupied(clipped, input.occupiedWindows);

      for (final free in freeWindows) {
        var cursor = free.start.toLocal();
        final end = free.end.toLocal();

        while (cursor.isBefore(end)) {
          final day = dateOnly(cursor);
          final boundary = nextDay(day);

          final segmentEnd = end.isBefore(boundary) ? end : boundary;

          if (segmentEnd.difference(cursor).inMinutes >=
              input.minimumBlockMinutes) {
            dates.add(day);
          }

          cursor = segmentEnd;
        }
      }
    }

    return dates;
  }

  static void addBlockMinutes({
    required StudyBlock block,
    required int weight,
    required Map<DateTime, int> dailyMinutes,
    required Map<DateTime, int> weightedMinutes,
  }) {
    var cursor = block.start.toLocal();
    final end = block.end.toLocal();

    while (cursor.isBefore(end)) {
      final day = dateOnly(cursor);
      final boundary = nextDay(day);

      final segmentEnd = end.isBefore(boundary) ? end : boundary;

      // Use cumulative elapsed minutes so splitting a block
      // at midnight does not lose fractional minutes.
      final minutes =
          segmentEnd.difference(block.start).inMinutes -
          cursor.difference(block.start).inMinutes;

      dailyMinutes.update(
        day,
        (value) => value + minutes,
        ifAbsent: () => minutes,
      );

      weightedMinutes.update(
        day,
        (value) => value + minutes * weight,
        ifAbsent: () => minutes * weight,
      );

      cursor = segmentEnd;
    }
  }

  OptimizationMetrics evaluate({
    required SchedulingInput input,
    required StudyPlan plan,
    required int constraintViolations,
  }) {
    if (constraintViolations < 0) {
      throw ArgumentError('Constraint violations cannot be negative.');
    }

    final pending = input.pendingAssignments;

    final assignments = {
      for (final assignment in pending) assignment.id: assignment,
    };

    final dates = availableDates(input);

    final dailyMinutes = <DateTime, int>{for (final date in dates) date: 0};

    final weightedMinutes = <DateTime, int>{for (final date in dates) date: 0};

    final scheduledByAssignment = <String, int>{};
    final completionTimes = <String, DateTime>{};

    for (final block in plan.blocks) {
      if (!block.isStudyBlock) continue;

      final assignment = assignments[block.assignmentId];

      if (assignment == null) continue;

      final minutes = block.durationMinutes;

      scheduledByAssignment.update(
        assignment.id,
        (value) => value + minutes,
        ifAbsent: () => minutes,
      );

      final previousCompletion = completionTimes[assignment.id];

      if (previousCompletion == null || block.end.isAfter(previousCompletion)) {
        completionTimes[assignment.id] = block.end;
      }

      addBlockMinutes(
        block: block,
        weight: difficultyWeight(assignment.difficulty),
        dailyMinutes: dailyMinutes,
        weightedMinutes: weightedMinutes,
      );
    }

    var requiredMinutes = 0;
    var scheduledMinutes = 0;
    var fullyScheduled = 0;
    var totalRisk = 0.0;

    for (final assignment in pending) {
      requiredMinutes += assignment.estimatedMinutes;

      final allocated = scheduledByAssignment[assignment.id] ?? 0;

      final completed = allocated >= assignment.estimatedMinutes;

      scheduledMinutes += math.min(allocated, assignment.estimatedMinutes);

      if (completed) {
        fullyScheduled++;
      }

      totalRisk += completionRisk(
        deadline: assignment.deadline,
        completionTime: completionTimes[assignment.id],
        fullyScheduled: completed,
      );
    }

    final peak = dailyMinutes.values.isEmpty
        ? 0
        : dailyMinutes.values.reduce(math.max);

    return OptimizationMetrics(
      requiredMinutes: requiredMinutes,
      scheduledMinutes: scheduledMinutes,
      unscheduledMinutes: requiredMinutes - scheduledMinutes,
      totalAssignments: pending.length,
      fullyScheduledAssignments: fullyScheduled,
      availableStudyDays: dates.length,
      activeStudyDays: dailyMinutes.values
          .where((minutes) => minutes > 0)
          .length,
      averageDailyMinutes: mean(dailyMinutes.values),
      workloadImbalance: standardDeviation(dailyMinutes.values),
      difficultyWeightedImbalance: standardDeviation(weightedMinutes.values),
      deadlineRisk: pending.isEmpty ? 0 : totalRisk / pending.length,
      peakDailyMinutes: peak,
      constraintViolations: constraintViolations,
      dailyStudyMinutes: dailyMinutes,
      dailyWeightedMinutes: weightedMinutes,
    );
  }
}
