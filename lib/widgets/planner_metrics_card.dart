import 'package:flutter/material.dart';

import '../services/scheduling_evaluator.dart';

class PlannerMetricsCard extends StatelessWidget {
  final SchedulingMetrics metrics;

  const PlannerMetricsCard({super.key, required this.metrics});

  String _formatMinutes(int minutes) {
    final hours = minutes ~/ 60;
    final remaining = minutes % 60;

    if (hours == 0) return '${remaining}m';
    if (remaining == 0) return '${hours}h';

    return '${hours}h ${remaining}m';
  }

  Widget _metric(BuildContext context, String label, String value) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(label),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final progress = (metrics.workloadPercentage / 100).clamp(0.0, 1.0);

    final statusColor = metrics.isFeasible
        ? colors.primaryContainer
        : colors.errorContainer;

    final statusMessage = !metrics.isFeasible
        ? 'Constraint violations detected. '
              'Do not use this schedule without reviewing it.'
        : metrics.isComplete
        ? 'All assignment workload has been scheduled.'
        : 'Partial schedule generated. '
              'Some assignment workload remains unscheduled.';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Schedule Results',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    metrics.isFeasible
                        ? Icons.check_circle_outline
                        : Icons.warning_amber,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(statusMessage)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${metrics.workloadPercentage.toStringAsFixed(1)}% '
              'of workload scheduled',
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: progress.toDouble()),
            const SizedBox(height: 16),
            Row(
              children: [
                _metric(
                  context,
                  'Assignments scheduled',
                  '${metrics.fullyScheduledAssignments}/'
                      '${metrics.totalAssignments}',
                ),
                _metric(
                  context,
                  'Constraint violations',
                  '${metrics.totalViolations}',
                ),
              ],
            ),
            Row(
              children: [
                _metric(
                  context,
                  'Scheduled study time',
                  _formatMinutes(metrics.scheduledMinutes),
                ),
                _metric(
                  context,
                  'Unscheduled study time',
                  _formatMinutes(metrics.unscheduledMinutes),
                ),
              ],
            ),
            const Divider(height: 24),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Constraint Evaluation'),
              children: [
                _constraint('Deadline violations', metrics.deadlineViolations),
                _constraint('Overlapping blocks', metrics.overlappingBlocks),
                _constraint(
                  'Availability violations',
                  metrics.availabilityViolations,
                ),
                _constraint(
                  'Existing session conflicts',
                  metrics.occupiedTimeConflicts,
                ),
                _constraint(
                  'Daily study limit violations',
                  metrics.dailyLimitViolations,
                ),
                _constraint(
                  'Prerequisite violations',
                  metrics.prerequisiteViolations,
                ),
                _constraint('Recovery gap violations', metrics.breakViolations),
                _constraint('Workload violations', metrics.workloadViolations),
                _constraint(
                  'Invalid study blocks',
                  metrics.invalidBlockViolations,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _constraint(String label, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Icon(
            count == 0 ? Icons.check_circle_outline : Icons.error_outline,
            color: count == 0 ? Colors.green : Colors.red,
            size: 18,
          ),
          const SizedBox(width: 8),
          Text('$count'),
        ],
      ),
    );
  }
}
