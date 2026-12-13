import 'dart:async';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

import '../models/app_config.dart';

class RemoteConfigService {
  final FirebaseRemoteConfig _remoteConfig;

  final StreamController<AppConfig> _controller =
      StreamController<AppConfig>.broadcast();

  StreamSubscription<RemoteConfigUpdate>? _subscription;

  Future<void>? _initialization;
  Future<void> _updateQueue = Future<void>.value();

  AppConfig _current = AppConfig.defaults;

  bool _disposed = false;

  RemoteConfigService({FirebaseRemoteConfig? remoteConfig})
    : _remoteConfig = remoteConfig ?? FirebaseRemoteConfig.instance;

  AppConfig get current => _current;

  Stream<AppConfig> get changes => _controller.stream;

  Future<void> initialize() {
    if (_disposed) {
      return Future<void>.value();
    }

    return _initialization ??= _initialize();
  }

  Future<void> _initialize() async {
    try {
      // Use a short fetch interval during development.
      await _remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: kDebugMode
              ? const Duration(seconds: 10)
              : const Duration(hours: 1),
        ),
      );

      await _remoteConfig.setDefaults(AppConfig.firebaseDefaults);

      // Restore previously fetched configuration values.
      await _remoteConfig.activate();

      if (_disposed) {
        return;
      }

      _publish(_readConfiguration());

      // Listen for changes published from Firebase Console.
      _subscription = _remoteConfig.onConfigUpdated.listen(
        (_) {
          unawaited(_queueActivation());
        },
        onError: (Object error) {
          debugPrint('Remote Config live update unavailable.');
        },
      );

      await refresh();
    } catch (_) {
      // Keep the current configuration when Firebase is unavailable.
      debugPrint(
        'Remote Config initialization unavailable. '
        'Using local or cached configuration.',
      );
    }
  }

  AppConfig _readConfiguration() {
    return AppConfig.fromMap({
      AppConfig.aiPlannerKey: _remoteConfig
          .getValue(AppConfig.aiPlannerKey)
          .asString(),
      AppConfig.graduateOptimizerKey: _remoteConfig
          .getValue(AppConfig.graduateOptimizerKey)
          .asString(),
      AppConfig.resourceSharingKey: _remoteConfig
          .getValue(AppConfig.resourceSharingKey)
          .asString(),
      AppConfig.campusBannerKey: _remoteConfig
          .getValue(AppConfig.campusBannerKey)
          .asString(),
      AppConfig.campusBannerMessageKey: _remoteConfig
          .getValue(AppConfig.campusBannerMessageKey)
          .asString(),
      AppConfig.maxOptimizationCandidatesKey: _remoteConfig
          .getValue(AppConfig.maxOptimizationCandidatesKey)
          .asString(),
    });
  }

  void _publish(AppConfig configuration) {
    if (_disposed || configuration == _current) {
      return;
    }

    _current = configuration;
    _controller.add(configuration);
  }

  // Serialize activation requests to avoid competing updates.
  Future<void> _queueActivation() {
    _updateQueue = _updateQueue.then((_) async {
      if (_disposed) {
        return;
      }

      try {
        await _remoteConfig.activate();

        if (!_disposed) {
          _publish(_readConfiguration());
        }
      } catch (_) {
        debugPrint(
          'Remote Config activation failed. '
          'Keeping previous configuration.',
        );
      }
    });

    return _updateQueue;
  }

  Future<bool> refresh() async {
    if (_disposed) {
      return false;
    }

    try {
      await _remoteConfig.fetch();

      if (_disposed) {
        return false;
      }

      await _queueActivation();

      return !_disposed;
    } catch (_) {
      debugPrint(
        'Remote Config fetch unavailable. '
        'Keeping previous configuration.',
      );

      return false;
    }
  }

  Future<void> dispose() async {
    if (_disposed) {
      return;
    }

    _disposed = true;

    await _subscription?.cancel();
    await _controller.close();
  }
}
