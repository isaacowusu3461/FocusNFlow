class OptimizationMetrics {
  final int requiredMinutes;
  final int scheduledMinutes;
  final int unscheduledMinutes;

  final int totalAssignments;
  final int fullyScheduledAssignments;

  final int availableStudyDays;
  final int activeStudyDays;

  final double averageDailyMinutes;
  final double workloadImbalance;
  final double difficultyWeightedImbalance;
  final double deadlineRisk;

  final int peakDailyMinutes;
  final int constraintViolations;

  final Map<DateTime, int> dailyStudyMinutes;
  final Map<DateTime, int> dailyWeightedMinutes;

  OptimizationMetrics({
    required this.requiredMinutes,
    required this.scheduledMinutes,
    required this.unscheduledMinutes,
    required this.totalAssignments,
    required this.fullyScheduledAssignments,
    required this.availableStudyDays,
    required this.activeStudyDays,
    required this.averageDailyMinutes,
    required this.workloadImbalance,
    required this.difficultyWeightedImbalance,
    required this.deadlineRisk,
    required this.peakDailyMinutes,
    required this.constraintViolations,
    required Map<DateTime, int> dailyStudyMinutes,
    required Map<DateTime, int> dailyWeightedMinutes,
  }) : dailyStudyMinutes = Map<DateTime, int>.unmodifiable(dailyStudyMinutes),
       dailyWeightedMinutes = Map<DateTime, int>.unmodifiable(
         dailyWeightedMinutes,
       );

  bool get isFeasible => constraintViolations == 0;

  int get unscheduledAssignmentCount =>
      totalAssignments - fullyScheduledAssignments;

  double get workloadCompletionPercentage {
    if (requiredMinutes == 0) return 100;

    return (scheduledMinutes / requiredMinutes * 100)
        .clamp(0.0, 100.0)
        .toDouble();
  }

  double get assignmentCompletionPercentage {
    if (totalAssignments == 0) return 100;

    return fullyScheduledAssignments / totalAssignments * 100;
  }

  double get deadlineRiskPercentage => deadlineRisk * 100;

  // Compare schedules in order of objective importance.
  // A negative result means the first schedule is preferred.
  static int compare(OptimizationMetrics first, OptimizationMetrics second) {
    final feasibility = first.constraintViolations.compareTo(
      second.constraintViolations,
    );

    if (feasibility != 0) return feasibility;

    final workload = first.unscheduledMinutes.compareTo(
      second.unscheduledMinutes,
    );

    if (workload != 0) return workload;

    final assignments = first.unscheduledAssignmentCount.compareTo(
      second.unscheduledAssignmentCount,
    );

    if (assignments != 0) return assignments;

    final risk = first.deadlineRisk.compareTo(second.deadlineRisk);

    if (risk != 0) return risk;

    final weightedBalance = first.difficultyWeightedImbalance.compareTo(
      second.difficultyWeightedImbalance,
    );

    if (weightedBalance != 0) return weightedBalance;

    final balance = first.workloadImbalance.compareTo(second.workloadImbalance);

    if (balance != 0) return balance;

    return first.peakDailyMinutes.compareTo(second.peakDailyMinutes);
  }

  Map<String, dynamic> toJson() {
    String dateKey(DateTime date) {
      final month = date.month.toString().padLeft(2, '0');
      final day = date.day.toString().padLeft(2, '0');

      return '${date.year}-$month-$day';
    }

    return {
      'requiredMinutes': requiredMinutes,
      'scheduledMinutes': scheduledMinutes,
      'unscheduledMinutes': unscheduledMinutes,
      'totalAssignments': totalAssignments,
      'fullyScheduledAssignments': fullyScheduledAssignments,
      'availableStudyDays': availableStudyDays,
      'activeStudyDays': activeStudyDays,
      'averageDailyMinutes': averageDailyMinutes,
      'workloadImbalance': workloadImbalance,
      'difficultyWeightedImbalance': difficultyWeightedImbalance,
      'deadlineRisk': deadlineRisk,
      'peakDailyMinutes': peakDailyMinutes,
      'constraintViolations': constraintViolations,
      'isFeasible': isFeasible,
      'workloadCompletionPercentage': workloadCompletionPercentage,
      'assignmentCompletionPercentage': assignmentCompletionPercentage,
      'dailyStudyMinutes': dailyStudyMinutes.map(
        (date, minutes) => MapEntry(dateKey(date), minutes),
      ),
      'dailyWeightedMinutes': dailyWeightedMinutes.map(
        (date, minutes) => MapEntry(dateKey(date), minutes),
      ),
    };
  }
}
