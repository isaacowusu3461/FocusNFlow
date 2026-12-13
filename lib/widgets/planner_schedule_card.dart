import 'package:flutter/material.dart';

import '../models/study_plan.dart';
import '../services/scheduling_engine.dart';

class PlannerScheduleCard extends StatelessWidget {
  final StudyPlan plan;

  const PlannerScheduleCard({super.key, required this.plan});

  static Map<String, List<StudyBlock>> groupBlocksByDay(
    List<StudyBlock> blocks,
  ) {
    final sorted = <StudyBlock>[...blocks]..sort(StudyBlock.compare);

    final grouped = <String, List<StudyBlock>>{};

    for (final block in sorted) {
      final key = SchedulingEngine.dateKey(block.start);

      grouped.putIfAbsent(key, () => <StudyBlock>[]);
      grouped[key]!.add(block);
    }

    return grouped;
  }

  String _formatTime(BuildContext context, DateTime date) {
    return TimeOfDay.fromDateTime(date.toLocal()).format(context);
  }

  void _showExplanation(BuildContext context, StudyBlock block) {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(block.title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (block.courseCode.isNotEmpty)
                Text('Course: ${block.courseCode}'),
              Text('Duration: ${block.durationMinutes} minutes'),
              const SizedBox(height: 16),
              const Text(
                'Scheduling Explanation',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                block.explanation.isEmpty
                    ? 'No additional explanation is available.'
                    : block.explanation,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBlock(BuildContext context, StudyBlock block) {
    final colors = Theme.of(context).colorScheme;
    final isStudy = block.isStudyBlock;

    final start = _formatTime(context, block.start);
    final end = _formatTime(context, block.end);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isStudy
            ? colors.primaryContainer.withValues(alpha: 0.4)
            : colors.secondaryContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(
            color: isStudy ? colors.primary : colors.secondary,
            width: 4,
          ),
        ),
      ),
      child: ListTile(
        leading: Icon(
          isStudy ? Icons.menu_book_outlined : Icons.coffee_outlined,
        ),
        title: Text(
          block.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$start – $end'),
            Text(
              isStudy
                  ? '${block.courseCode} • '
                        '${block.durationMinutes} minutes'
                  : '${block.durationMinutes} minutes of recovery',
            ),
          ],
        ),
        trailing: IconButton(
          tooltip: 'Scheduling explanation',
          icon: const Icon(Icons.info_outline),
          onPressed: () => _showExplanation(context, block),
        ),
      ),
    );
  }

  Widget _buildDay(BuildContext context, List<StudyBlock> blocks) {
    final date = blocks.first.start.toLocal();

    final title = MaterialLocalizations.of(context).formatFullDate(date);

    final studyMinutes = blocks
        .where((block) => block.isStudyBlock)
        .fold<int>(0, (total, block) => total + block.durationMinutes);

    final breakMinutes = blocks
        .where((block) => !block.isStudyBlock)
        .fold<int>(0, (total, block) => total + block.durationMinutes);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              '$studyMinutes minutes of study • '
              '$breakMinutes minutes of breaks',
            ),
            const SizedBox(height: 16),
            ...blocks.map((block) => _buildBlock(context, block)),
          ],
        ),
      ),
    );
  }

  Widget _buildUnscheduled(BuildContext context) {
    if (plan.unscheduledAssignments.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.warning_amber,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Unscheduled Assignments',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Review these assignments and adjust your '
              'availability, workload or planning preferences.',
            ),
            const SizedBox(height: 12),
            ...plan.unscheduledAssignments.map(
              (assignment) => ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(assignment.title),
                subtitle: Text(
                  '${assignment.remainingMinutes} minutes remaining',
                ),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            assignment.reasonLabel,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(assignment.explanation),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final grouped = groupBlocksByDay(plan.blocks);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Daily Study Schedule',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        if (grouped.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.event_busy_outlined, size: 48),
                  SizedBox(height: 12),
                  Text(
                    'No study blocks were scheduled.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ...grouped.values.map((blocks) => _buildDay(context, blocks)),
        const SizedBox(height: 12),
        _buildUnscheduled(context),
      ],
    );
  }
}
