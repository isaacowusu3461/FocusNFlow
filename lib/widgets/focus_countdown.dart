import 'package:flutter/material.dart';

import '../models/focus_timer.dart';

class FocusCountdown extends StatelessWidget {
  final FocusTimer timer;
  final DateTime now;

  const FocusCountdown({super.key, required this.timer, required this.now});

  String get _statusLabel {
    switch (timer.statusAt(now)) {
      case 'running':
        return 'Stay focused';

      case 'paused':
        return 'Session paused';

      case 'completed':
        return 'Session completed';

      default:
        return 'Ready to focus';
    }
  }

  @override
  Widget build(BuildContext context) {
    final remaining = timer.remainingAt(now);
    final completed = timer.isCompletedAt(now);

    final color = completed
        ? Colors.green.shade700
        : Theme.of(context).colorScheme.primary;

    return Column(
      children: [
        Semantics(
          label: 'Focus timer',
          value:
              '${remaining ~/ 60} minutes '
              '${remaining % 60} seconds remaining',
          child: ExcludeSemantics(
            child: SizedBox(
              width: 250,
              height: 250,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: timer.progressAt(now),
                      strokeWidth: 12,
                      strokeCap: StrokeCap.round,
                      backgroundColor: color.withValues(alpha: 0.12),
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        completed
                            ? Icons.check_circle_outline
                            : Icons.timer_outlined,
                        size: 32,
                        color: color,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        FocusTimer.formatSeconds(remaining),
                        key: const Key('focus_countdown'),
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(_statusLabel, style: const TextStyle(fontSize: 15)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        if (completed)
          const Card(
            elevation: 0,
            color: Color(0xFFF0FDF4),
            child: ListTile(
              leading: Icon(Icons.check_circle, color: Colors.green),
              title: Text('Great work!'),
              subtitle: Text(
                'Your focus session is complete. '
                'Take a short break before continuing.',
              ),
            ),
          ),
      ],
    );
  }
}
