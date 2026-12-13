import '../models/optimization_metrics.dart';
import '../models/optimization_result.dart';
import '../services/graduate_optimization_engine.dart';

import 'evaluation_dataset.dart';
import 'evaluation_scenario.dart';

class ScenarioEvaluation {
  final EvaluationScenario scenario;
  final OptimizationResult result;

  const ScenarioEvaluation({required this.scenario, required this.result});

  Map<String, dynamic> toJson() {
    return {
      'scenarioId': scenario.id,
      'scenarioName': scenario.name,
      'category': scenario.category,
      'requiredMinutes': scenario.requiredMinutes,
      ...result.toJson(),
    };
  }
}

class EvaluationReport {
  final String datasetVersion;
  final DateTime generatedAt;
  final List<ScenarioEvaluation> evaluations;

  EvaluationReport({
    required this.datasetVersion,
    required this.generatedAt,
    required List<ScenarioEvaluation> evaluations,
  }) : evaluations = List<ScenarioEvaluation>.unmodifiable(evaluations);

  int get scenarioCount => evaluations.length;

  int get improvedCount =>
      evaluations.where((item) => item.result.improvedOverBaseline).length;

  int get matchedCount =>
      evaluations.where((item) => item.result.matchesBaseline).length;

  int get worseCount => evaluations.where((item) {
    return OptimizationMetrics.compare(
          item.result.optimizedMetrics,
          item.result.baseline.metrics,
        ) >
        0;
  }).length;

  int get feasibleCount =>
      evaluations.where((item) => item.result.isFeasible).length;

  int get totalCandidates => evaluations.fold<int>(
    0,
    (sum, item) => sum + item.result.evaluatedCandidates,
  );

  int get rejectedCandidates => evaluations.fold<int>(
    0,
    (sum, item) => sum + item.result.rejectedCandidates,
  );

  static double average(Iterable<double> values) {
    final items = values.toList();

    if (items.isEmpty) return 0;

    return items.reduce((a, b) => a + b) / items.length;
  }

  Map<String, dynamic> summarizeStrategy(
    OptimizationMetrics Function(ScenarioEvaluation) select,
  ) {
    final metrics = evaluations.map(select).toList();

    final required = metrics.fold<int>(
      0,
      (sum, item) => sum + item.requiredMinutes,
    );

    final scheduled = metrics.fold<int>(
      0,
      (sum, item) => sum + item.scheduledMinutes,
    );

    final assignments = metrics.fold<int>(
      0,
      (sum, item) => sum + item.totalAssignments,
    );

    final completed = metrics.fold<int>(
      0,
      (sum, item) => sum + item.fullyScheduledAssignments,
    );

    final nonempty = metrics.where((item) => item.totalAssignments > 0);

    return {
      'requiredMinutes': required,
      'scheduledMinutes': scheduled,
      'unscheduledMinutes': required - scheduled,
      'totalAssignments': assignments,
      'fullyScheduledAssignments': completed,
      'workloadCompletionPercentage': required == 0
          ? 100.0
          : scheduled / required * 100,
      'assignmentCompletionPercentage': assignments == 0
          ? 100.0
          : completed / assignments * 100,
      'averageDeadlineRisk': average(nonempty.map((item) => item.deadlineRisk)),
      'averageWorkloadImbalance': average(
        nonempty.map((item) => item.workloadImbalance),
      ),
      'averageDifficultyWeightedImbalance': average(
        nonempty.map((item) => item.difficultyWeightedImbalance),
      ),
      'averagePeakDailyMinutes': average(
        nonempty.map((item) => item.peakDailyMinutes.toDouble()),
      ),
      'constraintViolations': metrics.fold<int>(
        0,
        (sum, item) => sum + item.constraintViolations,
      ),
      'feasibleScenarios': metrics.where((item) => item.isFeasible).length,
    };
  }

  Map<String, dynamic> summary() {
    return {
      'scenarioCount': scenarioCount,
      'improvedOverBaseline': improvedCount,
      'matchedBaseline': matchedCount,
      'worseThanBaseline': worseCount,
      'feasibleOptimizedScenarios': feasibleCount,
      'totalCandidates': totalCandidates,
      'rejectedCandidates': rejectedCandidates,
      'averageOptimizationMilliseconds': average(
        evaluations.map((item) => item.result.executionMilliseconds),
      ),
      'baseline': summarizeStrategy((item) => item.result.baseline.metrics),
      'intelligent': summarizeStrategy(
        (item) => item.result.intelligent.metrics,
      ),
      'optimized': summarizeStrategy((item) => item.result.optimizedMetrics),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'datasetVersion': datasetVersion,
      'generatedAt': generatedAt.toIso8601String(),
      'summary': summary(),
      'evaluations': evaluations.map((item) => item.toJson()).toList(),
    };
  }

  String toCsv() {
    final output = StringBuffer();

    output.writeln(
      'scenario_id,scenario_name,strategy,'
      'required_minutes,scheduled_minutes,unscheduled_minutes,'
      'fully_scheduled_assignments,total_assignments,'
      'workload_percentage,assignment_percentage,'
      'deadline_risk,workload_imbalance,'
      'difficulty_weighted_imbalance,peak_daily_minutes,'
      'constraint_violations,feasible',
    );

    String escape(String value) {
      return '"${value.replaceAll('"', '""')}"';
    }

    for (final evaluation in evaluations) {
      final strategies = {
        'deadline_first': evaluation.result.baseline.metrics,
        'intelligent': evaluation.result.intelligent.metrics,
        'optimized': evaluation.result.optimizedMetrics,
      };

      for (final entry in strategies.entries) {
        final metrics = entry.value;

        output.writeln(
          [
            evaluation.scenario.id,
            escape(evaluation.scenario.name),
            entry.key,
            metrics.requiredMinutes,
            metrics.scheduledMinutes,
            metrics.unscheduledMinutes,
            metrics.fullyScheduledAssignments,
            metrics.totalAssignments,
            metrics.workloadCompletionPercentage.toStringAsFixed(4),
            metrics.assignmentCompletionPercentage.toStringAsFixed(4),
            metrics.deadlineRisk.toStringAsFixed(6),
            metrics.workloadImbalance.toStringAsFixed(4),
            metrics.difficultyWeightedImbalance.toStringAsFixed(4),
            metrics.peakDailyMinutes,
            metrics.constraintViolations,
            metrics.isFeasible,
          ].join(','),
        );
      }
    }

    return output.toString();
  }

  String toMarkdown() {
    final output = StringBuffer();
    final data = summary();

    output.writeln('# Graduate Scheduling Evaluation Results');
    output.writeln();
    output.writeln('Dataset version: $datasetVersion');
    output.writeln('Generated: ${generatedAt.toIso8601String()}');
    output.writeln('Scenarios: $scenarioCount');
    output.writeln();
    output.writeln('## Overall Results');
    output.writeln();
    output.writeln('| Metric | Deadline-first | Intelligent | Optimized |');
    output.writeln('|---|---:|---:|---:|');

    final baseline = data['baseline'] as Map<String, dynamic>;
    final intelligent = data['intelligent'] as Map<String, dynamic>;
    final optimized = data['optimized'] as Map<String, dynamic>;

    String format(dynamic value) {
      if (value is double) {
        return value.toStringAsFixed(4);
      }

      return value.toString();
    }

    final labels = {
      'requiredMinutes': 'Required study minutes',
      'scheduledMinutes': 'Scheduled study minutes',
      'unscheduledMinutes': 'Unscheduled study minutes',
      'fullyScheduledAssignments': 'Fully scheduled assignments',
      'workloadCompletionPercentage': 'Workload completion (%)',
      'assignmentCompletionPercentage': 'Assignment completion (%)',
      'averageDeadlineRisk': 'Average deadline risk (0–1)',
      'averageWorkloadImbalance': 'Average workload imbalance',
      'averageDifficultyWeightedImbalance':
          'Average difficulty-weighted imbalance',
      'averagePeakDailyMinutes': 'Average peak daily minutes',
      'constraintViolations': 'Constraint violations',
      'feasibleScenarios': 'Feasible scenarios',
    };

    for (final entry in labels.entries) {
      output.writeln(
        '| ${entry.value} '
        '| ${format(baseline[entry.key])} '
        '| ${format(intelligent[entry.key])} '
        '| ${format(optimized[entry.key])} |',
      );
    }

    output.writeln();
    output.writeln('## Optimization Summary');
    output.writeln();
    output.writeln('- Improved over baseline: $improvedCount');
    output.writeln('- Matched baseline: $matchedCount');
    output.writeln('- Worse than baseline: $worseCount');
    output.writeln('- Feasible optimized scenarios: $feasibleCount');
    output.writeln('- Evaluated candidates: $totalCandidates');
    output.writeln('- Rejected candidates: $rejectedCandidates');
    output.writeln(
      '- Average optimization time: '
      '${format(data['averageOptimizationMilliseconds'])} ms',
    );

    output.writeln();
    output.writeln('## Scenario Results');
    output.writeln();
    output.writeln(
      '| ID | Scenario | Baseline minutes | Intelligent minutes '
      '| Optimized minutes | Comparison |',
    );
    output.writeln('|---|---|---:|---:|---:|---|');

    for (final item in evaluations) {
      final result = item.result;

      final comparison = result.improvedOverBaseline
          ? 'Improved'
          : result.matchesBaseline
          ? 'Matched'
          : 'Worse';

      output.writeln(
        '| ${item.scenario.id} '
        '| ${item.scenario.name} '
        '| ${result.baseline.metrics.scheduledMinutes} '
        '| ${result.intelligent.metrics.scheduledMinutes} '
        '| ${result.optimizedMetrics.scheduledMinutes} '
        '| $comparison |',
      );
    }

    output.writeln();
    output.writeln('## Interpretation Notes');
    output.writeln();
    output.writeln(
      'Improvement refers to the complete lexicographic '
      'objective ordering, not necessarily an improvement '
      'in every individual metric.',
    );
    output.writeln();
    output.writeln(
      'The evaluation uses synthetic scenarios. These results '
      'do not establish improvements in academic performance '
      'or student well-being.',
    );
    output.writeln();
    output.writeln(
      'Execution times are environment-dependent and should '
      'not be interpreted as universal device benchmarks.',
    );

    return output.toString();
  }
}

class EvaluationRunner {
  final GraduateOptimizationEngine engine;

  const EvaluationRunner({this.engine = const GraduateOptimizationEngine()});

  ScenarioEvaluation evaluate(EvaluationScenario scenario) {
    return ScenarioEvaluation(
      scenario: scenario,
      result: engine.optimize(scenario.input),
    );
  }

  EvaluationReport run({List<EvaluationScenario>? scenarios}) {
    final dataset = scenarios ?? EvaluationDataset.build();

    final results = dataset.map(evaluate).toList();

    return EvaluationReport(
      datasetVersion: EvaluationDataset.version,
      generatedAt: DateTime.now().toUtc(),
      evaluations: results,
    );
  }
}
