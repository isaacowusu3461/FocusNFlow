import 'optimization_metrics.dart';
import 'study_plan.dart';

class OptimizationCandidate {
  final String name;
  final String description;
  final StudyPlan plan;
  final OptimizationMetrics metrics;

  const OptimizationCandidate({
    required this.name,
    required this.description,
    required this.plan,
    required this.metrics,
  });

  bool get isFeasible => metrics.isFeasible;

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'strategy': plan.strategy.name,
      'metrics': metrics.toJson(),
    };
  }
}

class OptimizationResult {
  final OptimizationCandidate baseline;
  final OptimizationCandidate intelligent;
  final OptimizationCandidate selected;

  final List<OptimizationCandidate> candidates;
  final List<String> explanations;

  final int executionMicroseconds;

  OptimizationResult({
    required this.baseline,
    required this.intelligent,
    required this.selected,
    required List<OptimizationCandidate> candidates,
    required List<String> explanations,
    required this.executionMicroseconds,
  }) : candidates = List<OptimizationCandidate>.unmodifiable(candidates),
       explanations = List<String>.unmodifiable(explanations);

  StudyPlan get optimizedPlan => selected.plan;

  OptimizationMetrics get optimizedMetrics => selected.metrics;

  int get evaluatedCandidates => candidates.length;

  int get feasibleCandidates => candidates.where((candidate) {
    return candidate.isFeasible;
  }).length;

  int get rejectedCandidates => evaluatedCandidates - feasibleCandidates;

  bool get isFeasible => selected.isFeasible;

  bool get improvedOverBaseline =>
      OptimizationMetrics.compare(selected.metrics, baseline.metrics) < 0;

  bool get improvedOverIntelligent =>
      OptimizationMetrics.compare(selected.metrics, intelligent.metrics) < 0;

  bool get matchesBaseline =>
      OptimizationMetrics.compare(selected.metrics, baseline.metrics) == 0;

  bool get matchesIntelligent =>
      OptimizationMetrics.compare(selected.metrics, intelligent.metrics) == 0;

  int get additionalScheduledMinutes =>
      selected.metrics.scheduledMinutes - baseline.metrics.scheduledMinutes;

  int get additionalCompletedAssignments =>
      selected.metrics.fullyScheduledAssignments -
      baseline.metrics.fullyScheduledAssignments;

  double get workloadImprovementPercentagePoints =>
      selected.metrics.workloadCompletionPercentage -
      baseline.metrics.workloadCompletionPercentage;

  double get deadlineRiskReductionPercentagePoints =>
      (baseline.metrics.deadlineRisk - selected.metrics.deadlineRisk) * 100;

  double get workloadImbalanceReduction =>
      baseline.metrics.workloadImbalance - selected.metrics.workloadImbalance;

  double get weightedImbalanceReduction =>
      baseline.metrics.difficultyWeightedImbalance -
      selected.metrics.difficultyWeightedImbalance;

  double get executionMilliseconds => executionMicroseconds / 1000;

  Map<String, dynamic> toJson() {
    return {
      'baseline': baseline.toJson(),
      'intelligent': intelligent.toJson(),
      'selected': selected.toJson(),
      'evaluatedCandidates': evaluatedCandidates,
      'feasibleCandidates': feasibleCandidates,
      'rejectedCandidates': rejectedCandidates,
      'isFeasible': isFeasible,
      'improvedOverBaseline': improvedOverBaseline,
      'improvedOverIntelligent': improvedOverIntelligent,
      'additionalScheduledMinutes': additionalScheduledMinutes,
      'additionalCompletedAssignments': additionalCompletedAssignments,
      'workloadImprovementPercentagePoints':
          workloadImprovementPercentagePoints,
      'deadlineRiskReductionPercentagePoints':
          deadlineRiskReductionPercentagePoints,
      'workloadImbalanceReduction': workloadImbalanceReduction,
      'weightedImbalanceReduction': weightedImbalanceReduction,
      'executionMicroseconds': executionMicroseconds,
      'explanations': explanations,
      'candidates': candidates.map((candidate) => candidate.toJson()).toList(),
    };
  }
}
