import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_config.dart';
import '../services/remote_config_service.dart';

final remoteConfigServiceProvider = Provider<RemoteConfigService>((ref) {
  final service = RemoteConfigService();

  ref.onDispose(() {
    unawaited(service.dispose());
  });

  return service;
});

final appConfigProvider = NotifierProvider<AppConfigController, AppConfig>(
  AppConfigController.new,
);

class AppConfigController extends Notifier<AppConfig> {
  @override
  AppConfig build() {
    final service = ref.watch(remoteConfigServiceProvider);

    bool active = true;

    final subscription = service.changes.listen((configuration) {
      if (active) {
        state = configuration;
      }
    });

    ref.onDispose(() {
      active = false;
      unawaited(subscription.cancel());
    });

    unawaited(service.initialize());

    return service.current;
  }

  Future<bool> refresh() {
    return ref.read(remoteConfigServiceProvider).refresh();
  }
}

final aiPlannerEnabledProvider = Provider<bool>((ref) {
  return ref.watch(
    appConfigProvider.select((config) => config.aiPlannerEnabled),
  );
});

final graduateOptimizerEnabledProvider = Provider<bool>((ref) {
  return ref.watch(
    appConfigProvider.select((config) => config.graduateOptimizerEnabled),
  );
});

final resourceSharingEnabledProvider = Provider<bool>((ref) {
  return ref.watch(
    appConfigProvider.select((config) => config.resourceSharingEnabled),
  );
});

final optimizationCandidateLimitProvider = Provider<int>((ref) {
  return ref.watch(
    appConfigProvider.select((config) => config.maxOptimizationCandidates),
  );
});
