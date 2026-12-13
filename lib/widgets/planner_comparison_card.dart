import 'package:flutter/material.dart';

import '../providers/planner_provider.dart';

class PlannerComparisonCard extends StatelessWidget {
  final PlannerResult result;

  const PlannerComparisonCard({super.key, required this.result});

  static String comparisonSummary(PlannerResult result) {
    final intelligent = result.intelligentMetrics;
    final baseline = result.baselineMetrics;

    if (!intelligent.isFeasible && !baseline.isFeasible) {
      return 'Neither strategy produced a feasible schedule.';
    }

    if (!intelligent.isFeasible) {
      return 'The baseline produced a feasible schedule, '
          'but the intelligent planner did not.';
    }

    if (!baseline.isFeasible) {
      return 'The intelligent planner produced a feasible '
          'schedule, but the baseline did not.';
    }

    final improvement = result.workloadImprovement;

    if (improvement > 0.01) {
      return 'The intelligent planner scheduled '
          '${improvement.toStringAsFixed(1)} percentage points '
          'more workload than the baseline.';
    }

    if (improvement < -0.01) {
      return 'The deadline-first baseline scheduled '
          '${improvement.abs().toStringAsFixed(1)} percentage '
          'points more workload than the intelligent planner.';
    }

    return 'Both strategies scheduled approximately the same '
        'percentage of the available assignment workload.';
  }

  Widget _progress(
    BuildContext context,
    String label,
    double percentage,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label)),
            Text('${percentage.toStringAsFixed(1)}%'),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: (percentage / 100).clamp(0.0, 1.0).toDouble(),
          color: color,
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  TableRow _row(
    String label,
    String intelligent,
    String baseline, {
    bool header = false,
  }) {
    final style = TextStyle(
      fontWeight: header ? FontWeight.bold : FontWeight.normal,
    );

    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(label, style: style),
        ),
        Padding(
          padding: const EdgeInsets.all(6),
          child: Text(intelligent, style: style, textAlign: TextAlign.center),
        ),
        Padding(
          padding: const EdgeInsets.all(6),
          child: Text(baseline, style: style, textAlign: TextAlign.center),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final intelligent = result.intelligentMetrics;
    final baseline = result.baselineMetrics;
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Compare Scheduling Strategies',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Both strategies use the same assignments, '
              'availability and scheduling constraints.',
            ),
            const SizedBox(height: 20),
            _progress(
              context,
              'Intelligent Planner',
              intelligent.workloadPercentage,
              colors.primary,
            ),
            _progress(
              context,
              'Deadline-First Baseline',
              baseline.workloadPercentage,
              colors.secondary,
            ),
            const Divider(),
            Table(
              columnWidths: const {
                0: FlexColumnWidth(2),
                1: FlexColumnWidth(1),
                2: FlexColumnWidth(1),
              },
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              border: TableBorder(
                horizontalInside: BorderSide(color: colors.outlineVariant),
              ),
              children: [
                _row('Metric', 'Intelligent', 'Baseline', header: true),
                _row(
                  'Assignments scheduled',
                  '${intelligent.fullyScheduledAssignments}/'
                      '${intelligent.totalAssignments}',
                  '${baseline.fullyScheduledAssignments}/'
                      '${baseline.totalAssignments}',
                ),
                _row(
                  'Study minutes',
                  '${intelligent.scheduledMinutes}',
                  '${baseline.scheduledMinutes}',
                ),
                _row(
                  'Unscheduled minutes',
                  '${intelligent.unscheduledMinutes}',
                  '${baseline.unscheduledMinutes}',
                ),
                _row(
                  'Constraint violations',
                  '${intelligent.totalViolations}',
                  '${baseline.totalViolations}',
                ),
                _row(
                  'Daily imbalance (min)',
                  intelligent.dailyWorkloadImbalance.toStringAsFixed(1),
                  baseline.dailyWorkloadImbalance.toStringAsFixed(1),
                ),
                _row(
                  'Feasible',
                  intelligent.isFeasible ? 'Yes' : 'No',
                  baseline.isFeasible ? 'Yes' : 'No',
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(comparisonSummary(result)),
            const SizedBox(height: 12),
            const Text(
              'Lower daily workload imbalance indicates '
              'a more evenly distributed study workload. '
              'Neither strategy guarantees an optimal schedule.',
            ),
          ],
        ),
      ),
    );
  }
}
