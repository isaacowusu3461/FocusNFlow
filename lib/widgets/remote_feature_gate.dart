import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_config.dart';
import '../providers/remote_config_provider.dart';

enum RemoteFeature { aiPlanner, graduateOptimizer, resourceSharing }

class RemoteFeatureGate extends ConsumerWidget {
  final RemoteFeature feature;
  final Widget child;
  final Widget Function(BuildContext, Widget)? disabledBuilder;

  const RemoteFeatureGate({
    super.key,
    required this.feature,
    required this.child,
    this.disabledBuilder,
  });

  static bool isEnabled(AppConfig configuration, RemoteFeature feature) {
    return switch (feature) {
      RemoteFeature.aiPlanner => configuration.aiPlannerEnabled,
      RemoteFeature.graduateOptimizer => configuration.graduateOptimizerEnabled,
      RemoteFeature.resourceSharing => configuration.resourceSharingEnabled,
    };
  }

  static String featureName(RemoteFeature feature) {
    return switch (feature) {
      RemoteFeature.aiPlanner => 'AI Study Planner',
      RemoteFeature.graduateOptimizer => 'Graduate Study Optimizer',
      RemoteFeature.resourceSharing => 'Study Resource Sharing',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configuration = ref.watch(appConfigProvider);

    if (isEnabled(configuration, feature)) {
      return child;
    }

    final theme = Theme.of(context);

    final unavailable = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.construction_outlined,
              size: 64,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 20),
            Text(
              featureName(feature),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            const Text(
              'This feature is temporarily unavailable.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Please check again later. Your existing '
              'academic information has not been deleted.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () async {
                final refreshed = await ref
                    .read(appConfigProvider.notifier)
                    .refresh();

                if (!context.mounted) {
                  return;
                }

                ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                  SnackBar(
                    content: Text(
                      refreshed
                          ? 'Configuration checked.'
                          : 'Unable to refresh configuration.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Check Availability'),
            ),
          ],
        ),
      ),
    );

    return disabledBuilder?.call(context, unavailable)
        ?? unavailable;
  }
}
