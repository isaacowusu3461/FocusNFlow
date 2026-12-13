import 'package:flutter/material.dart';

import '../models/optimization_metrics.dart';
import '../models/optimization_result.dart';
import '../providers/optimization_provider.dart';

import 'planner_schedule_card.dart';

class OptimizationResultsCard extends StatelessWidget {
  final OptimizationResult result;
  final OptimizationView selectedView;
  final ValueChanged<OptimizationView> onViewChanged;

  const OptimizationResultsCard({
    super.key,
    required this.result,
    required this.selectedView,
    required this.onViewChanged,
  });

  static double percentageReduction(double baseline, double optimized) {
    if (baseline <= 0) return 0;

    return (baseline - optimized) / baseline * 100;
  }

  static String comparisonSummary(OptimizationResult result) {
    if (!result.isFeasible) {
      return 'No feasible optimized schedule is available.';
    }

    if (result.improvedOverBaseline) {
      return 'The selected schedule improves the defined '
          'optimization objectives compared with the '
          'deadline-first baseline.';
    }

    if (result.matchesBaseline) {
      return 'The selected schedule matches the baseline '
          'according to the optimization objectives.';
    }

    return 'The selected schedule does not improve '
        'the baseline objectives.';
  }

  OptimizationCandidate get selectedCandidate {
    return switch (selectedView) {
      OptimizationView.baseline => result.baseline,
      OptimizationView.intelligent => result.intelligent,
      OptimizationView.optimized => result.selected,
    };
  }

  Widget _metric(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildMetrics(BuildContext context, OptimizationMetrics metrics) {
    final color = metrics.isFeasible
        ? Colors.green.shade700
        : Theme.of(context).colorScheme.error;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              selectedCandidate.name,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              metrics.isFeasible
                  ? 'Feasible schedule'
                  : 'Constraint violations detected',
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            Text(
              'Workload completion: '
              '${metrics.workloadCompletionPercentage.toStringAsFixed(1)}%',
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (metrics.workloadCompletionPercentage / 100)
                  .clamp(0.0, 1.0)
                  .toDouble(),
            ),
            const SizedBox(height: 12),
            _metric('Scheduled workload', '${metrics.scheduledMinutes} min'),
            _metric(
              'Unscheduled workload',
              '${metrics.unscheduledMinutes} min',
            ),
            _metric(
              'Fully scheduled assignments',
              '${metrics.fullyScheduledAssignments}'
                  '/${metrics.totalAssignments}',
            ),
            _metric(
              'Deadline risk score',
              '${(metrics.deadlineRisk * 100).toStringAsFixed(1)}%',
            ),
            _metric(
              'Daily workload imbalance',
              metrics.workloadImbalance.toStringAsFixed(2),
            ),
            _metric(
              'Difficulty-weighted imbalance',
              metrics.difficultyWeightedImbalance.toStringAsFixed(2),
            ),
            _metric('Peak daily workload', '${metrics.peakDailyMinutes} min'),
            _metric('Constraint violations', '${metrics.constraintViolations}'),
            const SizedBox(height: 8),
            const Text(
              'Deadline risk is a scheduling score, not a '
              'calibrated probability of missing a deadline.',
            ),
          ],
        ),
      ),
    );
  }

  DataRow _comparisonRow(
    String label,
    String Function(OptimizationMetrics) value,
  ) {
    return DataRow(
      cells: [
        DataCell(Text(label)),
        DataCell(Text(value(result.baseline.metrics))),
        DataCell(Text(value(result.intelligent.metrics))),
        DataCell(Text(value(result.optimizedMetrics))),
      ],
    );
  }

  Widget _buildComparison(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Strategy comparison',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'All strategies are evaluated against '
              'the same original scheduling constraints.',
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 20,
                columns: const [
                  DataColumn(label: Text('Metric')),
                  DataColumn(label: Text('Baseline')),
                  DataColumn(label: Text('Intelligent')),
                  DataColumn(label: Text('Optimized')),
                ],
                rows: [
                  _comparisonRow(
                    'Scheduled minutes',
                    (m) => '${m.scheduledMinutes}',
                  ),
                  _comparisonRow(
                    'Completed assignments',
                    (m) => '${m.fullyScheduledAssignments}',
                  ),
                  _comparisonRow(
                    'Workload completion',
                    (m) =>
                        '${m.workloadCompletionPercentage.toStringAsFixed(1)}%',
                  ),
                  _comparisonRow(
                    'Deadline risk',
                    (m) => '${(m.deadlineRisk * 100).toStringAsFixed(1)}%',
                  ),
                  _comparisonRow(
                    'Workload imbalance',
                    (m) => m.workloadImbalance.toStringAsFixed(2),
                  ),
                  _comparisonRow(
                    'Weighted imbalance',
                    (m) => m.difficultyWeightedImbalance.toStringAsFixed(2),
                  ),
                  _comparisonRow(
                    'Peak daily minutes',
                    (m) => '${m.peakDailyMinutes}',
                  ),
                  _comparisonRow(
                    'Violations',
                    (m) => '${m.constraintViolations}',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(comparisonSummary(result)),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchDetails(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Optimization search',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            _metric('Evaluated candidates', '${result.evaluatedCandidates}'),
            _metric('Feasible candidates', '${result.feasibleCandidates}'),
            _metric('Rejected candidates', '${result.rejectedCandidates}'),
            _metric(
              'Execution time',
              '${result.executionMilliseconds.toStringAsFixed(2)} ms',
            ),
            _metric('Selected configuration', result.selected.name),
            const SizedBox(height: 8),
            const Text(
              'The optimizer selects the best feasible '
              'candidate from a bounded search. Global '
              'optimality is not guaranteed.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExplanations() {
    return Card(
      child: ExpansionTile(
        key: const Key('optimization_explanations'),
        leading: const Icon(Icons.info_outline),
        title: const Text('Optimization explanations'),
        children: result.explanations.map((explanation) {
          return ListTile(
            leading: const Icon(Icons.arrow_right),
            title: Text(explanation),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final candidate = selectedCandidate;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<OptimizationView>(
          segments: const [
            ButtonSegment(
              value: OptimizationView.baseline,
              label: Text('Baseline'),
            ),
            ButtonSegment(
              value: OptimizationView.intelligent,
              label: Text('Intelligent'),
            ),
            ButtonSegment(
              value: OptimizationView.optimized,
              label: Text('Optimized'),
            ),
          ],
          selected: {selectedView},
          onSelectionChanged: (selection) {
            onViewChanged(selection.first);
          },
        ),
        const SizedBox(height: 12),
        _buildMetrics(context, candidate.metrics),
        const SizedBox(height: 8),
        _buildComparison(context),
        const SizedBox(height: 8),
        _buildSearchDetails(context),
        const SizedBox(height: 8),
        _buildExplanations(),
        const SizedBox(height: 8),
        if (candidate.isFeasible)
          PlannerScheduleCard(plan: candidate.plan)
        else
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'This candidate contains constraint violations. '
                'Its schedule is not recommended for use.',
              ),
            ),
          ),
      ],
    );
  }
}
