import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'messaging_service.dart';

class NotificationLifecycleService {
  final MessagingService messagingService;

  String? _activeUserId;

  bool _deviceRegistered = false;
  bool _notificationsEnabled = true;
  bool _campusAnnouncementsEnabled = false;
  bool _signingOut = false;

  int _sessionVersion = 0;

  Future<void> _pendingOperation = Future<void>.value();

  NotificationLifecycleService({required this.messagingService});

  String? get activeUserId => _activeUserId;

  bool get deviceRegistered => _deviceRegistered;

  bool get notificationsEnabled => _notificationsEnabled;

  bool get campusAnnouncementsEnabled => _campusAnnouncementsEnabled;

  bool get isSigningOut => _signingOut;

  bool get isSupported => messagingService.isSupported;

  String _notificationKey(String userId) {
    return 'notifications_enabled_$userId';
  }

  String _campusKey(String userId) {
    return 'campus_announcements_enabled_$userId';
  }

  // Run operations sequentially to prevent overlapping
  // registration, settings changes, and logout operations.
  Future<T> _runSequentially<T>(Future<T> Function() operation) {
    final result = _pendingOperation.then((_) => operation());

    _pendingOperation = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    return result;
  }

  bool _isCurrentSession(String userId, int version) {
    return _activeUserId == userId &&
        _sessionVersion == version &&
        !_signingOut;
  }

  Future<void> initialize() {
    return _runSequentially(() async {
      if (!isSupported) {
        return;
      }

      await messagingService.initialize();
    });
  }

  // Restore the notification settings for the current account.
  Future<void> _loadPreferences(String userId) async {
    final preferences = await SharedPreferences.getInstance();

    _notificationsEnabled =
        preferences.getBool(_notificationKey(userId)) ?? true;

    _campusAnnouncementsEnabled =
        preferences.getBool(_campusKey(userId)) ?? false;
  }

  Future<bool> activateUser(String userId) {
    final version = _sessionVersion;

    return _runSequentially(() async {
      if (userId.isEmpty || _signingOut || version != _sessionVersion) {
        return false;
      }

      if (_activeUserId != userId) {
        _activeUserId = userId;
        _deviceRegistered = false;

        await _loadPreferences(userId);
      }

      if (!isSupported || !_isCurrentSession(userId, version)) {
        return false;
      }

      try {
        await messagingService.initialize();

        // Do not automatically register a device when
        // notifications have been disabled by the user.
        if (!_notificationsEnabled) {
          await messagingService.unregisterDevice();

          _deviceRegistered = false;

          return false;
        }

        final registered = await messagingService.registerDevice();

        if (!_isCurrentSession(userId, version)) {
          return false;
        }

        _deviceRegistered = registered;

        if (_deviceRegistered) {
          await messagingService.setCampusAnnouncementsEnabled(
            _campusAnnouncementsEnabled,
          );
        }

        return _deviceRegistered;
      } catch (_) {
        _deviceRegistered = false;

        debugPrint('Automatic notification registration failed.');

        return false;
      }
    });
  }

  // Request permission when the user explicitly enables
  // push notifications from the settings screen.
  Future<bool> enableNotifications() {
    return _runSequentially(() async {
      final userId = _activeUserId;
      final version = _sessionVersion;

      if (!isSupported || userId == null || _signingOut) {
        return false;
      }

      final registered = await messagingService.registerDevice(
        requestNotifications: true,
      );

      if (!_isCurrentSession(userId, version)) {
        return false;
      }

      _deviceRegistered = registered;

      if (!registered) {
        return false;
      }

      final preferences = await SharedPreferences.getInstance();

      await preferences.setBool(_notificationKey(userId), true);

      _notificationsEnabled = true;

      await messagingService.setCampusAnnouncementsEnabled(
        _campusAnnouncementsEnabled,
      );

      return true;
    });
  }

  Future<void> disableNotifications() {
    return _runSequentially(() async {
      final userId = _activeUserId;

      if (userId == null || _signingOut) {
        return;
      }

      final preferences = await SharedPreferences.getInstance();

      // Persist the disabled state before unregistering.
      // This prevents automatic registration on restart.
      await preferences.setBool(_notificationKey(userId), false);

      await preferences.setBool(_campusKey(userId), false);

      _notificationsEnabled = false;
      _campusAnnouncementsEnabled = false;
      _deviceRegistered = false;

      if (isSupported) {
        await messagingService.unregisterDevice();
      }
    });
  }

  Future<bool> hasPermission() async {
    if (!isSupported) {
      return false;
    }

    return messagingService.hasPermission();
  }

  Future<bool> setCampusAnnouncementsEnabled(bool enabled) {
    return _runSequentially(() async {
      final userId = _activeUserId;
      final version = _sessionVersion;

      if (!isSupported || userId == null || _signingOut) {
        return false;
      }

      if (enabled) {
        if (!_notificationsEnabled ||
            !_deviceRegistered ||
            !await messagingService.hasPermission()) {
          return false;
        }
      }

      await messagingService.setCampusAnnouncementsEnabled(enabled);

      if (!_isCurrentSession(userId, version)) {
        return false;
      }

      final preferences = await SharedPreferences.getInstance();

      await preferences.setBool(_campusKey(userId), enabled);

      _campusAnnouncementsEnabled = enabled;

      return true;
    });
  }

  // Remove the device registration before ending
  // the Firebase Authentication session.
  Future<void> prepareForLogout() {
    _signingOut = true;
    _sessionVersion++;

    return _runSequentially(() async {
      try {
        if (isSupported) {
          await messagingService.unregisterDevice();
        }

        _deviceRegistered = false;
        _campusAnnouncementsEnabled = false;
      } catch (_) {
        _signingOut = false;

        rethrow;
      }
    });
  }

  // Clear session state without deleting the user's
  // saved notification preferences.
  void clearSession() {
    _sessionVersion++;

    _activeUserId = null;
    _deviceRegistered = false;
    _notificationsEnabled = true;
    _campusAnnouncementsEnabled = false;
    _signingOut = false;
  }

  void cancelLogout() {
    _signingOut = false;
  }
}
