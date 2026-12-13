import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/evaluation/evaluation_dataset.dart';
import 'package:focusnflow/evaluation/evaluation_runner.dart';
import 'package:focusnflow/models/optimization_metrics.dart';

void main() {
  const runner = EvaluationRunner();

  late EvaluationReport report;
  late Map<String, ScenarioEvaluation> results;

  setUpAll(() {
    report = runner.run();

    results = {for (final item in report.evaluations) item.scenario.id: item};
  });

  test('T1: Evaluates all 20 scenarios', () {
    expect(report.scenarioCount, 20);
  });

  test('T2: Every optimized schedule is feasible', () {
    expect(report.feasibleCount, 20);
  });

  test('T3: No optimized result is worse than baseline', () {
    expect(report.worseCount, 0);
  });

  test('T4: Optimization comparisons account for all scenarios', () {
    expect(
      report.improvedCount + report.matchedCount + report.worseCount,
      report.scenarioCount,
    );
  });

  test('T5: Optimized results are not worse than intelligent', () {
    for (final item in report.evaluations) {
      expect(
        OptimizationMetrics.compare(
          item.result.optimizedMetrics,
          item.result.intelligent.metrics,
        ),
        lessThanOrEqualTo(0),
      );
    }
  });

  test('T6: Every scenario respects candidate budget', () {
    for (final item in report.evaluations) {
      expect(item.result.evaluatedCandidates, inInclusiveRange(2, 24));
    }
  });

  test('T7: Candidate counts remain consistent', () {
    for (final item in report.evaluations) {
      expect(
        item.result.feasibleCandidates + item.result.rejectedCandidates,
        item.result.evaluatedCandidates,
      );
    }
  });

  test('T8: All strategies use identical required workload', () {
    for (final item in report.evaluations) {
      final required = item.scenario.requiredMinutes;

      expect(item.result.baseline.metrics.requiredMinutes, required);
      expect(item.result.intelligent.metrics.requiredMinutes, required);
      expect(item.result.optimizedMetrics.requiredMinutes, required);
    }
  });

  test('T9: Scheduled workload never exceeds required workload', () {
    for (final item in report.evaluations) {
      final metrics = item.result.optimizedMetrics;

      expect(
        metrics.scheduledMinutes,
        lessThanOrEqualTo(metrics.requiredMinutes),
      );
    }
  });

  test('T10: Single assignment is fully scheduled', () {
    final metrics = results['E01']!.result.optimizedMetrics;

    expect(metrics.scheduledMinutes, 120);
    expect(metrics.unscheduledMinutes, 0);
  });

  test('T11: Insufficient availability reports remaining workload', () {
    expect(
      results['E06']!.result.optimizedMetrics.unscheduledMinutes,
      greaterThan(0),
    );
  });

  test('T12: Missing prerequisite remains unscheduled', () {
    final plan = results['E10']!.result.optimizedPlan;

    expect(
      plan.unscheduledAssignments.any((item) => item.assignmentId == 'A1'),
      isTrue,
    );
  });

  test('T13: Circular dependencies remain unscheduled', () {
    final plan = results['E11']!.result.optimizedPlan;

    final ids = plan.unscheduledAssignments.map((item) => item.assignmentId);

    expect(ids, containsAll(['A1', 'A2']));
  });

  test('T14: Overdue assignment is not scheduled', () {
    final plan = results['E12']!.result.optimizedPlan;

    expect(
      plan.blocks.any(
        (block) => block.isStudyBlock && block.assignmentId == 'A1',
      ),
      isFalse,
    );
  });

  test('T15: Completed assignments are excluded', () {
    final metrics = results['E13']!.result.optimizedMetrics;

    expect(metrics.requiredMinutes, 120);
    expect(metrics.totalAssignments, 1);
  });

  test('T16: Empty workload produces an empty schedule', () {
    expect(results['E14']!.result.optimizedPlan.blocks, isEmpty);
  });

  test('T17: Empty availability preserves unscheduled workload', () {
    final metrics = results['E15']!.result.optimizedMetrics;

    expect(metrics.scheduledMinutes, 0);
    expect(metrics.unscheduledMinutes, 180);
  });

  test('T18: Strict daily limit remains enforced', () {
    final metrics = results['E16']!.result.optimizedMetrics;

    expect(metrics.peakDailyMinutes, lessThanOrEqualTo(60));
  });

  test('T19: Summary contains all three strategies', () {
    final summary = report.summary();

    expect(summary['baseline'], isA<Map>());
    expect(summary['intelligent'], isA<Map>());
    expect(summary['optimized'], isA<Map>());
  });

  test('T20: Optimized summary has zero constraint violations', () {
    final summary = report.summary()['optimized'] as Map<String, dynamic>;

    expect(summary['constraintViolations'], 0);
  });

  test('T21: Report exports valid JSON', () {
    final encoded = jsonEncode(report.toJson());

    final decoded = jsonDecode(encoded) as Map<String, dynamic>;

    expect((decoded['evaluations'] as List).length, 20);
  });

  test('T22: CSV contains 60 strategy result rows', () {
    final lines = const LineSplitter().convert(report.toCsv());

    expect(lines.length, 61);
    expect(lines.first, startsWith('scenario_id'));
  });

  test('T23: Markdown contains research results', () {
    final markdown = report.toMarkdown();

    expect(markdown, contains('## Overall Results'));
    expect(markdown, contains('## Optimization Summary'));
    expect(markdown, contains('## Scenario Results'));
    expect(markdown, contains('E20'));
  });

  test('T24: Repeated experiments produce identical metrics', () {
    final repeated = runner.run();

    for (var index = 0; index < report.scenarioCount; index++) {
      final first = report.evaluations[index];
      final second = repeated.evaluations[index];

      expect(first.scenario.id, second.scenario.id);

      expect(
        first.result.optimizedMetrics.toJson(),
        second.result.optimizedMetrics.toJson(),
      );

      expect(first.result.selected.name, second.result.selected.name);
    }
  });

  test('T25: Runner supports a custom scenario subset', () {
    final subset = EvaluationDataset.build().take(2).toList();

    final result = runner.run(scenarios: subset);

    expect(result.scenarioCount, 2);
    expect(result.evaluations.first.scenario.id, 'E01');
  });
}
