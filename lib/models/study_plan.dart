enum SchedulingStrategy { deadlineFirst, intelligent }

enum StudyBlockType { study, studyBreak }

enum UnscheduledReason {
  deadlinePassed,
  insufficientAvailability,
  dailyLimitReached,
  prerequisiteMissing,
  prerequisiteIncomplete,
  circularDependency,
  outsidePlanningHorizon,
  invalidAssignment,
}

class StudyBlock {
  final String assignmentId;
  final String title;
  final String courseCode;
  final DateTime start;
  final DateTime end;
  final StudyBlockType type;
  final String explanation;

  StudyBlock({
    required this.assignmentId,
    required this.title,
    required this.courseCode,
    required this.start,
    required this.end,
    required this.type,
    this.explanation = '',
  }) {
    if (!end.isAfter(start)) {
      throw ArgumentError('Study block end must be after its start.');
    }

    if (type == StudyBlockType.study && assignmentId.trim().isEmpty) {
      throw ArgumentError('Study blocks require an assignment identifier.');
    }
  }

  int get durationMinutes {
    return end.difference(start).inMinutes;
  }

  bool get isStudyBlock {
    return type == StudyBlockType.study;
  }

  bool overlaps(StudyBlock other) {
    return start.isBefore(other.end) && end.isAfter(other.start);
  }

  static int compare(StudyBlock first, StudyBlock second) {
    final result = first.start.compareTo(second.start);

    if (result != 0) {
      return result;
    }

    return first.end.compareTo(second.end);
  }
}

class UnscheduledAssignment {
  final String assignmentId;
  final String title;
  final int remainingMinutes;
  final UnscheduledReason reason;
  final String explanation;

  const UnscheduledAssignment({
    required this.assignmentId,
    required this.title,
    required this.remainingMinutes,
    required this.reason,
    required this.explanation,
  });

  String get reasonLabel {
    switch (reason) {
      case UnscheduledReason.deadlinePassed:
        return 'Deadline has passed';

      case UnscheduledReason.insufficientAvailability:
        return 'Insufficient available study time';

      case UnscheduledReason.dailyLimitReached:
        return 'Daily study limit reached';

      case UnscheduledReason.prerequisiteMissing:
        return 'Missing prerequisite assignment';

      case UnscheduledReason.prerequisiteIncomplete:
        return 'Prerequisite is incomplete';

      case UnscheduledReason.circularDependency:
        return 'Circular assignment dependency';

      case UnscheduledReason.outsidePlanningHorizon:
        return 'Outside the planning period';

      case UnscheduledReason.invalidAssignment:
        return 'Invalid assignment information';
    }
  }
}

class StudyPlan {
  final String id;
  final SchedulingStrategy strategy;
  final DateTime generatedAt;
  final DateTime planningStart;
  final DateTime planningEnd;

  final List<StudyBlock> blocks;
  final List<UnscheduledAssignment> unscheduledAssignments;

  final int totalRequiredMinutes;
  final int totalAssignments;
  final int fullyScheduledAssignments;

  StudyPlan({
    required this.id,
    required this.strategy,
    required this.generatedAt,
    required this.planningStart,
    required this.planningEnd,
    required List<StudyBlock> blocks,
    required List<UnscheduledAssignment> unscheduledAssignments,
    required this.totalRequiredMinutes,
    required this.totalAssignments,
    required this.fullyScheduledAssignments,
  }) : blocks = List<StudyBlock>.unmodifiable(
         <StudyBlock>[...blocks]..sort(StudyBlock.compare),
       ),
       unscheduledAssignments = List<UnscheduledAssignment>.unmodifiable(
         unscheduledAssignments,
       ) {
    if (!planningEnd.isAfter(planningStart)) {
      throw ArgumentError('Invalid planning period.');
    }

    if (totalRequiredMinutes < 0 ||
        totalAssignments < 0 ||
        fullyScheduledAssignments < 0 ||
        fullyScheduledAssignments > totalAssignments) {
      throw ArgumentError('Invalid study plan totals.');
    }
  }

  int get scheduledStudyMinutes {
    return blocks
        .where((block) => block.isStudyBlock)
        .fold(0, (total, block) => total + block.durationMinutes);
  }

  int get scheduledBreakMinutes {
    return blocks
        .where((block) => !block.isStudyBlock)
        .fold(0, (total, block) => total + block.durationMinutes);
  }

  int get unscheduledMinutes {
    return unscheduledAssignments.fold(
      0,
      (total, assignment) => total + assignment.remainingMinutes,
    );
  }

  double get scheduledWorkloadPercentage {
    if (totalRequiredMinutes == 0) {
      return 100;
    }

    return scheduledStudyMinutes / totalRequiredMinutes * 100;
  }

  double get assignmentCompletionPercentage {
    if (totalAssignments == 0) {
      return 100;
    }

    return fullyScheduledAssignments / totalAssignments * 100;
  }

  bool get hasOverlappingBlocks {
    for (int i = 0; i < blocks.length; i++) {
      for (int j = i + 1; j < blocks.length; j++) {
        if (blocks[i].overlaps(blocks[j])) {
          return true;
        }
      }
    }

    return false;
  }

  bool get isFullyScheduled {
    return fullyScheduledAssignments == totalAssignments &&
        unscheduledAssignments.isEmpty &&
        scheduledStudyMinutes == totalRequiredMinutes &&
        !hasOverlappingBlocks;
  }

  String get strategyLabel {
    switch (strategy) {
      case SchedulingStrategy.deadlineFirst:
        return 'Deadline-First Baseline';

      case SchedulingStrategy.intelligent:
        return 'Intelligent Study Planner';
    }
  }

  List<StudyBlock> blocksForDate(DateTime date) {
    final localDate = date.toLocal();

    final dayStart = DateTime(localDate.year, localDate.month, localDate.day);

    final dayEnd = DateTime(localDate.year, localDate.month, localDate.day + 1);

    return blocks.where((block) {
      return block.start.isBefore(dayEnd) && block.end.isAfter(dayStart);
    }).toList();
  }
}
