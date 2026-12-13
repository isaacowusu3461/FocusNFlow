import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/crashlytics_provider.dart';
import '../../services/crashlytics_service.dart';

class CrashlyticsTestScreen extends ConsumerStatefulWidget {
  const CrashlyticsTestScreen({super.key});

  @override
  ConsumerState<CrashlyticsTestScreen> createState() =>
      _CrashlyticsTestScreenState();
}

class _CrashlyticsTestScreenState extends ConsumerState<CrashlyticsTestScreen> {
  bool _isReporting = false;

  Future<void> _reportNonFatal() async {
    if (_isReporting) return;

    setState(() {
      _isReporting = true;
    });

    try {
      await ref.read(crashlyticsServiceProvider).reportTestNonFatal();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Non-fatal reporting requested. '
            'Verify delivery in Firebase Console.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isReporting = false;
        });
      }
    }
  }

  Future<void> _triggerFatalCrash() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Trigger controlled crash?'),
          content: const Text(
            'This will intentionally terminate FocusNFlow. '
            'Reopen the application afterward so Crashlytics '
            'can upload the crash report.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Trigger Crash'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    await ref.read(crashlyticsServiceProvider).triggerTestCrash();
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.watch(crashlyticsServiceProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Crashlytics Diagnostics')),
      body: !CrashlyticsService.testCrashEnabled || !service.canTriggerTestCrash
          ? const Center(child: Text('Crashlytics test controls are disabled.'))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Icon(Icons.monitor_heart_outlined, size: 64),
                const SizedBox(height: 16),
                Text(
                  'Firebase Crashlytics',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'This screen is available only in builds '
                  'with diagnostic testing enabled. '
                  'It verifies fatal and non-fatal reporting.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Non-fatal error',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Reports a controlled exception '
                          'without closing the application.',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _isReporting ? null : _reportNonFatal,
                  icon: const Icon(Icons.report_problem_outlined),
                  label: Text(
                    _isReporting ? 'Reporting...' : 'Report Non-Fatal Error',
                  ),
                ),
                const SizedBox(height: 24),
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Fatal crash',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Intentionally terminates the '
                          'application to verify fatal '
                          'crash reporting.',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _triggerFatalCrash,
                  icon: const Icon(Icons.warning_amber),
                  label: const Text('Trigger Controlled Crash'),
                ),
              ],
            ),
    );
  }
}
