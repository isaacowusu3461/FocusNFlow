import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ResearchResultsScreen extends StatefulWidget {
  const ResearchResultsScreen({super.key});

  static double reduction(num baseline, num optimized) {
    if (baseline <= 0) return 0;

    return (baseline - optimized) / baseline * 100;
  }

  static Future<Map<String, dynamic>> loadResearchResults() async {
    final content = await rootBundle.loadString(
      'assets/evaluation/research_summary.json',
    );

    return jsonDecode(content) as Map<String, dynamic>;
  }

  @override
  State<ResearchResultsScreen> createState() => _ResearchResultsScreenState();
}

class _ResearchResultsScreenState extends State<ResearchResultsScreen> {
  late Future<Map<String, dynamic>> _results;

  @override
  void initState() {
    super.initState();

    _results = ResearchResultsScreen.loadResearchResults();
  }

  void _retry() {
    setState(() {
      _results = ResearchResultsScreen.loadResearchResults();
    });
  }

  Widget _summaryCard(String label, String value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon),
            const SizedBox(height: 8),
            Text(label),
            const SizedBox(height: 6),
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }

  Widget _bar(String label, double value, double maximum, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(label)),
              Text(value.toStringAsFixed(2)),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            minHeight: 12,
            borderRadius: BorderRadius.circular(6),
            value: maximum <= 0
                ? 0
                : (value / maximum).clamp(0.0, 1.0).toDouble(),
            color: color,
          ),
        ],
      ),
    );
  }

  Widget _comparisonChart({
    required String title,
    required double baseline,
    required double intelligent,
    required double optimized,
  }) {
    final maximum = [
      baseline,
      intelligent,
      optimized,
    ].reduce((a, b) => a > b ? a : b);

    final reduction = ResearchResultsScreen.reduction(baseline, optimized);

    final description = reduction >= 0
        ? '${reduction.toStringAsFixed(2)}% reduction'
        : '${reduction.abs().toStringAsFixed(2)}% increase';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text('Lower is better'),
            const SizedBox(height: 8),
            _bar('Deadline-first', baseline, maximum, Colors.blueGrey),
            _bar('Intelligent', intelligent, maximum, Colors.blue),
            _bar('Graduate optimization', optimized, maximum, Colors.green),
            const Divider(),
            Text(description, style: Theme.of(context).textTheme.titleLarge),
            const Text('Compared with the deadline-first baseline'),
          ],
        ),
      ),
    );
  }

  Widget _buildTable(
    Map<String, dynamic> baseline,
    Map<String, dynamic> intelligent,
    Map<String, dynamic> optimized,
  ) {
    String format(dynamic value) {
      if (value is double) {
        return value.toStringAsFixed(2);
      }

      return value.toString();
    }

    DataRow row(String label, String key) {
      return DataRow(
        cells: [
          DataCell(Text(label)),
          DataCell(Text(format(baseline[key]))),
          DataCell(Text(format(intelligent[key]))),
          DataCell(Text(format(optimized[key]))),
        ],
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Experimental comparison',
              style: Theme.of(context).textTheme.titleLarge,
            ),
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
                  row('Required minutes', 'requiredMinutes'),
                  row('Scheduled minutes', 'scheduledMinutes'),
                  row('Unscheduled minutes', 'unscheduledMinutes'),
                  row(
                    'Fully scheduled assignments',
                    'fullyScheduledAssignments',
                  ),
                  row(
                    'Workload completion (%)',
                    'workloadCompletionPercentage',
                  ),
                  row(
                    'Assignment completion (%)',
                    'assignmentCompletionPercentage',
                  ),
                  row('Deadline risk (0–1)', 'averageDeadlineRisk'),
                  row('Constraint violations', 'constraintViolations'),
                  row('Feasible scenarios', 'feasibleScenarios'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults(Map<String, dynamic> data) {
    final summary = Map<String, dynamic>.from(data['summary'] as Map);

    final baseline = Map<String, dynamic>.from(summary['baseline'] as Map);

    final intelligent = Map<String, dynamic>.from(
      summary['intelligent'] as Map,
    );

    final optimized = Map<String, dynamic>.from(summary['optimized'] as Map);

    double metric(Map<String, dynamic> strategy, String key) {
      return (strategy[key] as num).toDouble();
    }

    final scenarioCount = summary['scenarioCount'] as int;
    final improved = summary['improvedOverBaseline'] as int;

    final improvementPercentage = scenarioCount == 0
        ? 0.0
        : improved / scenarioCount * 100;

    final executionTime = (summary['averageOptimizationMilliseconds'] as num)
        .toDouble();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Graduate research evaluation',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text('Dataset version: ${data['datasetVersion']}'),
        const SizedBox(height: 4),
        Text('Source: ${data['dataSource']}'),
        const SizedBox(height: 12),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'These are previously generated experimental '
              'results using synthetic academic data. They '
              'are separate from your personal study plan.',
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _summaryCard(
                'Improved scenarios',
                '$improved/$scenarioCount',
                Icons.trending_up,
              ),
            ),
            Expanded(
              child: _summaryCard(
                'Feasible scenarios',
                '${summary['feasibleOptimizedScenarios']}'
                    '/$scenarioCount',
                Icons.verified_outlined,
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: _summaryCard(
                'Improvement rate',
                '${improvementPercentage.toStringAsFixed(1)}%',
                Icons.bar_chart,
              ),
            ),
            Expanded(
              child: _summaryCard(
                'Candidates evaluated',
                '${summary['totalCandidates']}',
                Icons.account_tree_outlined,
              ),
            ),
          ],
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Experiment summary',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text('Improved: ${summary['improvedOverBaseline']}'),
                Text('Matched: ${summary['matchedBaseline']}'),
                Text('Worse: ${summary['worseThanBaseline']}'),
                Text(
                  'Rejected candidates: '
                  '${summary['rejectedCandidates']}',
                ),
                Text(
                  'Average optimization time: '
                  '${executionTime.toStringAsFixed(2)} ms',
                ),
                const SizedBox(height: 8),
                const Text(
                  'Execution time was measured in the '
                  'local development test environment.',
                ),
              ],
            ),
          ),
        ),
        _comparisonChart(
          title: 'Daily workload imbalance',
          baseline: metric(baseline, 'averageWorkloadImbalance'),
          intelligent: metric(intelligent, 'averageWorkloadImbalance'),
          optimized: metric(optimized, 'averageWorkloadImbalance'),
        ),
        _comparisonChart(
          title: 'Difficulty-weighted imbalance',
          baseline: metric(baseline, 'averageDifficultyWeightedImbalance'),
          intelligent: metric(
            intelligent,
            'averageDifficultyWeightedImbalance',
          ),
          optimized: metric(optimized, 'averageDifficultyWeightedImbalance'),
        ),
        _comparisonChart(
          title: 'Average peak daily study minutes',
          baseline: metric(baseline, 'averagePeakDailyMinutes'),
          intelligent: metric(intelligent, 'averagePeakDailyMinutes'),
          optimized: metric(optimized, 'averagePeakDailyMinutes'),
        ),
        _buildTable(baseline, intelligent, optimized),
        const Card(
          child: ExpansionTile(
            title: Text('Research methodology and limitations'),
            children: [
              ListTile(
                title: Text('Experimental methodology'),
                subtitle: Text(
                  'Twenty fixed scenarios compare three '
                  'scheduling approaches using identical '
                  'original scheduling constraints.',
                ),
              ),
              ListTile(
                title: Text('Selection guarantee'),
                subtitle: Text(
                  'The baseline is included in the candidate '
                  'set. Non-inferiority is therefore partly '
                  'a property of the selection method.',
                ),
              ),
              ListTile(
                title: Text('Synthetic data'),
                subtitle: Text(
                  'The results do not establish improvements '
                  'in actual grades, student health or '
                  'academic performance.',
                ),
              ),
              ListTile(
                title: Text('Optimization limitations'),
                subtitle: Text(
                  'The bounded heuristic search does not '
                  'guarantee a globally optimal schedule.',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _results,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 40),
                  const SizedBox(height: 12),
                  const Text('Unable to load the research results.'),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _retry, child: const Text('Retry')),
                ],
              ),
            ),
          );
        }

        return _buildResults(snapshot.data!);
      },
    );
  }
}
