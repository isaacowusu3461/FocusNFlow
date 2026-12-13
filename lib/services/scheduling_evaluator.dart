import 'dart:math' as math;

import '../models/scheduling_input.dart';
import '../models/study_plan.dart';
import 'scheduling_engine.dart';

class SchedulingMetrics {
  final int totalAssignments;
  final int fullyScheduledAssignments;
  final int requiredMinutes;
  final int scheduledMinutes;
  final int unscheduledMinutes;
  final int deadlineViolations;
  final int overlappingBlocks;
  final int availabilityViolations;
  final int occupiedTimeConflicts;
  final int dailyLimitViolations;
  final int prerequisiteViolations;
  final int breakViolations;
  final int workloadViolations;
  final int invalidBlockViolations;

  final double dailyWorkloadImbalance;
  final Map<String, int> dailyStudyMinutes;

  SchedulingMetrics({
    required this.totalAssignments,
    required this.fullyScheduledAssignments,
    required this.requiredMinutes,
    required this.scheduledMinutes,
    required this.unscheduledMinutes,
    required this.deadlineViolations,
    required this.overlappingBlocks,
    required this.availabilityViolations,
    required this.occupiedTimeConflicts,
    required this.dailyLimitViolations,
    required this.prerequisiteViolations,
    required this.breakViolations,
    required this.workloadViolations,
    required this.invalidBlockViolations,
    required this.dailyWorkloadImbalance,
    required Map<String, int> dailyStudyMinutes,
  }) : dailyStudyMinutes = Map.unmodifiable(dailyStudyMinutes);

  double get completionPercentage {
    if (totalAssignments == 0) {
      return 100;
    }

    return fullyScheduledAssignments / totalAssignments * 100;
  }

  double get workloadPercentage {
    if (requiredMinutes == 0) {
      return 100;
    }

    return scheduledMinutes / requiredMinutes * 100;
  }

  int get totalViolations {
    return deadlineViolations +
        overlappingBlocks +
        availabilityViolations +
        occupiedTimeConflicts +
        dailyLimitViolations +
        prerequisiteViolations +
        breakViolations +
        workloadViolations +
        invalidBlockViolations;
  }

  bool get isFeasible => totalViolations == 0;

  bool get isComplete =>
      isFeasible &&
      unscheduledMinutes == 0 &&
      fullyScheduledAssignments == totalAssignments;

  Map<String, dynamic> toMap() {
    return {
      'totalAssignments': totalAssignments,
      'fullyScheduledAssignments': fullyScheduledAssignments,
      'requiredMinutes': requiredMinutes,
      'scheduledMinutes': scheduledMinutes,
      'unscheduledMinutes': unscheduledMinutes,
      'completionPercentage': completionPercentage,
      'workloadPercentage': workloadPercentage,
      'deadlineViolations': deadlineViolations,
      'overlappingBlocks': overlappingBlocks,
      'availabilityViolations': availabilityViolations,
      'occupiedTimeConflicts': occupiedTimeConflicts,
      'dailyLimitViolations': dailyLimitViolations,
      'prerequisiteViolations': prerequisiteViolations,
      'breakViolations': breakViolations,
      'workloadViolations': workloadViolations,
      'invalidBlockViolations': invalidBlockViolations,
      'totalViolations': totalViolations,
      'dailyWorkloadImbalance': dailyWorkloadImbalance,
      'dailyStudyMinutes': dailyStudyMinutes,
      'isFeasible': isFeasible,
      'isComplete': isComplete,
    };
  }
}

class SchedulingEvaluator {
  const SchedulingEvaluator();

  SchedulingMetrics evaluate(SchedulingInput input, StudyPlan plan) {
    final assignments = {
      for (final assignment in input.assignments) assignment.id: assignment,
    };

    final completed = <String>{
      for (final assignment in input.assignments)
        if (assignment.isCompleted) assignment.id,
    };

    final available = SchedulingEngine.mergeWindows(input.availableWindows);

    final allocated = <String, int>{};
    final daily = <String, int>{};

    // Include available days with zero scheduled study minutes.
    for (final window in SchedulingEngine.buildFreeWindows(input)) {
      daily[SchedulingEngine.dateKey(window.start)] = 0;
    }

    var deadlineViolations = 0;
    var overlappingBlocks = 0;
    var availabilityViolations = 0;
    var occupiedTimeConflicts = 0;
    var prerequisiteViolations = 0;
    var breakViolations = 0;
    var invalidBlockViolations = 0;
    var scheduledMinutes = 0;

    StudyBlock? previousStudyBlock;

    final blocks = <StudyBlock>[...plan.blocks]..sort(StudyBlock.compare);

    for (var i = 0; i < blocks.length; i++) {
      final block = blocks[i];

      for (var j = i + 1; j < blocks.length; j++) {
        if (!blocks[j].start.isBefore(block.end)) {
          break;
        }

        if (block.overlaps(blocks[j])) {
          overlappingBlocks++;
        }
      }

      final blockWindow = StudyTimeWindow(start: block.start, end: block.end);

      if (!input.planningWindow.containsWindow(blockWindow) ||
          !available.any((window) => window.containsWindow(blockWindow))) {
        availabilityViolations++;
      }

      if (input.occupiedWindows.any((window) => window.overlaps(blockWindow))) {
        occupiedTimeConflicts++;
      }

      if (!block.isStudyBlock) {
        continue;
      }

      if (previousStudyBlock != null &&
          block.start.difference(previousStudyBlock.end) <
              Duration(minutes: input.breakMinutes)) {
        breakViolations++;
      }

      previousStudyBlock = block;

      final assignment = assignments[block.assignmentId];

      if (assignment == null || assignment.isCompleted) {
        invalidBlockViolations++;
        continue;
      }

      if (block.durationMinutes <= 0 ||
          block.durationMinutes > input.preferredBlockMinutes) {
        invalidBlockViolations++;
      }

      if (block.end.isAfter(assignment.deadline)) {
        deadlineViolations++;
      }

      // A prerequisite must have finished before this block starts.
      for (final prerequisite in assignment.prerequisiteIds) {
        if (completed.contains(prerequisite)) {
          continue;
        }

        final required = assignments[prerequisite];

        if (required == null) {
          prerequisiteViolations++;
          continue;
        }

        final finishedMinutes = blocks
            .where(
              (item) =>
                  item.isStudyBlock &&
                  item.assignmentId == prerequisite &&
                  !item.end.isAfter(block.start),
            )
            .fold<int>(0, (total, item) => total + item.durationMinutes);

        if (finishedMinutes < required.estimatedMinutes) {
          prerequisiteViolations++;
        }
      }

      final previousMinutes = allocated[assignment.id] ?? 0;

      final remainingBeforeBlock =
          assignment.estimatedMinutes - previousMinutes;

      if (block.durationMinutes < input.minimumBlockMinutes &&
          block.durationMinutes != remainingBeforeBlock) {
        invalidBlockViolations++;
      }

      allocated[assignment.id] = previousMinutes + block.durationMinutes;

      scheduledMinutes += block.durationMinutes;

      // Account for blocks crossing midnight.
      final dailySegments = SchedulingEngine.splitByDay([blockWindow]);

      for (final segment in dailySegments) {
        final key = SchedulingEngine.dateKey(segment.start);

        daily[key] = (daily[key] ?? 0) + segment.durationMinutes;
      }
    }

    final dailyLimitViolations = daily.values
        .where((minutes) => minutes > input.maxStudyMinutesPerDay)
        .length;

    var fullyScheduled = 0;
    var requiredMinutes = 0;
    var unscheduledMinutes = 0;
    var workloadViolations = 0;

    for (final assignment in input.pendingAssignments) {
      final required = math.max(0, assignment.estimatedMinutes);

      final actual = allocated[assignment.id] ?? 0;

      requiredMinutes += required;

      if (actual > required) {
        workloadViolations++;
      }

      if (required > 0 && actual >= required) {
        fullyScheduled++;
      }

      unscheduledMinutes += math.max(0, required - actual);
    }

    return SchedulingMetrics(
      totalAssignments: input.pendingAssignments.length,
      fullyScheduledAssignments: fullyScheduled,
      requiredMinutes: requiredMinutes,
      scheduledMinutes: scheduledMinutes,
      unscheduledMinutes: unscheduledMinutes,
      deadlineViolations: deadlineViolations,
      overlappingBlocks: overlappingBlocks,
      availabilityViolations: availabilityViolations,
      occupiedTimeConflicts: occupiedTimeConflicts,
      dailyLimitViolations: dailyLimitViolations,
      prerequisiteViolations: prerequisiteViolations,
      breakViolations: breakViolations,
      workloadViolations: workloadViolations,
      invalidBlockViolations: invalidBlockViolations,
      dailyWorkloadImbalance: calculateImbalance(daily.values.toList()),
      dailyStudyMinutes: daily,
    );
  }

  // Population standard deviation of daily study minutes.
  static double calculateImbalance(List<int> minutes) {
    if (minutes.isEmpty) {
      return 0;
    }

    final mean =
        minutes.fold<int>(0, (total, value) => total + value) / minutes.length;

    final variance =
        minutes.fold<double>(
          0,
          (total, value) => total + math.pow(value - mean, 2).toDouble(),
        ) /
        minutes.length;

    return math.sqrt(variance);
  }
}
