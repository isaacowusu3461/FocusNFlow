import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MessagingService {
  final FirebaseMessaging _messaging;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FlutterLocalNotificationsPlugin _localNotifications;

  StreamSubscription<String>? _registrationSubscription;
  StreamSubscription<String>? _unregistrationSubscription;
  StreamSubscription<RemoteMessage>? _messageSubscription;
  StreamSubscription<RemoteMessage>? _messageOpenedSubscription;

  Completer<String>? _registrationCompleter;

  Future<void>? _initializationFuture;

  String? _registeredToken;
  String? _registeredUserId;

  bool _initialized = false;
  bool _registrationEnabled = false;
  bool _campusAnnouncementsEnabled = false;
  bool _disposed = false;

  int _registrationVersion = 0;

  Map<String, dynamic>? _initialNotificationPayload;

  static const String channelId = 'focusnflow_notifications';
  static const String channelName = 'FocusNFlow Notifications';
  static const String campusTopic = 'campus_announcements';

  static const String _registrationStorageKey =
      'focusnflow_device_registration';

  static const Duration registrationTimeout = Duration(seconds: 30);

  static const Duration operationTimeout = Duration(seconds: 15);

  final StreamController<Map<String, dynamic>> _notificationTaps =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get notificationTaps => _notificationTaps.stream;

  MessagingService({
    FirebaseMessaging? messaging,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FlutterLocalNotificationsPlugin? localNotifications,
  }) : _messaging = messaging ?? FirebaseMessaging.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _localNotifications =
           localNotifications ?? FlutterLocalNotificationsPlugin();

  bool get isInitialized => _initialized;

  bool get isRegistered =>
      _registrationEnabled &&
      _registeredToken != null &&
      _registeredUserId != null &&
      _auth.currentUser?.uid == _registeredUserId;

  String? get registeredInstallationId => _registeredToken;

  String? get registeredUserId => _registeredUserId;

  bool get isSupported {
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  }

  // Validate that a registration operation still belongs
  // to the current authentication session.
  bool _isCurrentRegistration(String userId, int version) {
    return !_disposed &&
        _registrationEnabled &&
        _registrationVersion == version &&
        _registeredUserId == userId &&
        _auth.currentUser?.uid == userId;
  }

  Future<void> initialize() async {
    if (_disposed || !isSupported || _initialized) {
      return;
    }

    final existingInitialization = _initializationFuture;

    if (existingInitialization != null) {
      await existingInitialization;
      return;
    }

    final initialization = _initializeInternal();

    _initializationFuture = initialization;

    try {
      await initialization;
    } finally {
      if (identical(_initializationFuture, initialization)) {
        _initializationFuture = null;
      }
    }
  }

  Future<void> _initializeInternal() async {
    const androidSettings = AndroidInitializationSettings('ic_notification');

    const initializationSettings = InitializationSettings(
      android: androidSettings,
    );

    await _localNotifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;

        if (payload == null || payload.isEmpty) {
          return;
        }

        try {
          final decoded = jsonDecode(payload);

          if (decoded is Map<String, dynamic>) {
            _emitNotificationTap(decoded);
          }
        } catch (_) {
          debugPrint('Invalid notification payload.');
        }
      },
    );

    const channel = AndroidNotificationChannel(
      channelId,
      channelName,
      description: 'Study sessions, messages, and resources.',
      importance: Importance.high,
      enableVibration: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);

    // Restore registration information saved during
    // an earlier application session.
    await _restoreRegistration();

    // The new Firebase Messaging API returns an
    // installation ID through the registration event.
    _registrationSubscription = _messaging.onRegistered.listen(
      (installationId) async {
        await _handleRegistration(installationId);
      },
      onError: (Object error) {
        debugPrint('FCM registration failed.');

        final completer = _registrationCompleter;

        if (completer != null && !completer.isCompleted) {
          completer.completeError(error);
        }
      },
    );

    _unregistrationSubscription = _messaging.onUnregistered.listen(
      (installationId) async {
        await _handleUnregistration(installationId);
      },
      onError: (Object error) {
        debugPrint('FCM unregistration event failed.');
      },
    );

    // Display notifications received while the app is open.
    _messageSubscription = FirebaseMessaging.onMessage.listen((message) async {
      try {
        await showForegroundNotification(message);
      } catch (_) {
        debugPrint('Unable to display foreground notification.');
      }
    });

    // Handle notifications opened from the background.
    _messageOpenedSubscription = FirebaseMessaging.onMessageOpenedApp.listen((
      message,
    ) {
      _emitNotificationTap(_payloadFromMessage(message));
    });

    // Check whether a notification launched the application.
    await _loadInitialNotification();

    _initialized = true;
  }

  // Store the installation ID and its associated account
  // together to avoid partially saved registration records.
  Future<void> _persistRegistration(
    String userId,
    String installationId,
  ) async {
    final preferences = await SharedPreferences.getInstance();

    final saved = await preferences.setString(
      _registrationStorageKey,
      jsonEncode({'userId': userId, 'installationId': installationId}),
    );

    if (!saved) {
      throw StateError('Unable to persist device registration.');
    }
  }

  Future<void> _restoreRegistration() async {
    final preferences = await SharedPreferences.getInstance();

    final stored = preferences.getString(_registrationStorageKey);

    if (stored == null || stored.isEmpty) {
      return;
    }

    try {
      final decoded = jsonDecode(stored);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid registration record.');
      }

      final userId = decoded['userId'];
      final installationId = decoded['installationId'];

      if (userId is! String ||
          installationId is! String ||
          !isValidToken(userId) ||
          !isValidToken(installationId)) {
        throw const FormatException('Invalid registration information.');
      }

      _registeredUserId = userId;
      _registeredToken = installationId;

      // Restoring a record does not mean the device
      // has been registered successfully in this session.
      _registrationEnabled = false;
    } catch (_) {
      await preferences.remove(_registrationStorageKey);

      _registeredUserId = null;
      _registeredToken = null;
      _registrationEnabled = false;

      debugPrint('Invalid saved device registration removed.');
    }
  }

  Future<void> _clearPersistedRegistration() async {
    final preferences = await SharedPreferences.getInstance();

    final removed = await preferences.remove(_registrationStorageKey);

    if (!removed) {
      throw StateError('Unable to clear saved device registration.');
    }
  }

  // Build a notification payload without introducing
  // private group information into the push message.
  Map<String, dynamic> _payloadFromMessage(RemoteMessage message) {
    final payload = Map<String, dynamic>.from(message.data);

    if (payload['type'] == 'campus_announcement') {
      payload['title'] =
          message.notification?.title ??
          payload['title'] ??
          'Campus Announcement';

      payload['body'] = message.notification?.body ?? payload['body'] ?? '';
    }

    return payload;
  }

  Future<void> _loadInitialNotification() async {
    try {
      final message = await _messaging.getInitialMessage().timeout(
        operationTimeout,
      );

      if (message != null) {
        _initialNotificationPayload = _payloadFromMessage(message);

        return;
      }

      // A locally displayed notification may also
      // launch the application from a terminated state.
      final launchDetails = await _localNotifications
          .getNotificationAppLaunchDetails()
          .timeout(operationTimeout);

      if (launchDetails?.didNotificationLaunchApp != true) {
        return;
      }

      final payload = launchDetails?.notificationResponse?.payload;

      if (payload == null || payload.isEmpty) {
        return;
      }

      final decoded = jsonDecode(payload);

      if (decoded is Map<String, dynamic>) {
        _initialNotificationPayload = decoded;
      }
    } catch (_) {
      debugPrint('Unable to retrieve initial notification.');
    }
  }

  // Consume the initial notification only once.
  Map<String, dynamic>? takeInitialNotification() {
    final payload = _initialNotificationPayload;

    _initialNotificationPayload = null;

    if (payload == null) {
      return null;
    }

    return Map<String, dynamic>.from(payload);
  }

  void _emitNotificationTap(Map<String, dynamic> payload) {
    if (_disposed || _notificationTaps.isClosed) {
      return;
    }

    final isCampusAnnouncement = payload['type'] == 'campus_announcement';

    if (!isCampusAnnouncement) {
      final user = _auth.currentUser;

      if (user == null || payload['recipientId'] != user.uid) {
        return;
      }
    }

    _notificationTaps.add(Map<String, dynamic>.from(payload));
  }

  Future<void> _handleRegistration(String installationId) async {
    final userId = _registeredUserId;
    final version = _registrationVersion;
    final completer = _registrationCompleter;

    if (userId == null || !_isCurrentRegistration(userId, version)) {
      return;
    }

    try {
      if (!isValidToken(installationId)) {
        throw ArgumentError('Invalid installation ID.');
      }

      final previousToken = _registeredToken;

      // Save the registration locally before the network
      // write so cleanup can be retried after a restart.
      await _persistRegistration(userId, installationId);

      if (!_isCurrentRegistration(userId, version)) {
        throw StateError('Registration session changed.');
      }

      _registeredToken = installationId;

      await _saveToken(userId, installationId, version);

      if (previousToken != null &&
          previousToken != installationId &&
          _auth.currentUser?.uid == userId) {
        await _deleteTokenDocument(userId, previousToken);
      }

      if (!_isCurrentRegistration(userId, version)) {
        throw StateError('Registration session changed.');
      }

      if (completer != null && !completer.isCompleted) {
        completer.complete(installationId);
      }
    } catch (error) {
      debugPrint('Unable to save device registration.');

      if (completer != null && !completer.isCompleted) {
        completer.completeError(error);
      }
    }
  }

  Future<void> _handleUnregistration(String installationId) async {
    final userId = _registeredUserId;

    if (userId == null ||
        _auth.currentUser?.uid != userId ||
        !isValidToken(installationId)) {
      return;
    }

    try {
      await _deleteTokenDocument(userId, installationId);

      if (_registeredToken == installationId && _registeredUserId == userId) {
        _registeredToken = null;
        _registrationEnabled = false;

        await _clearPersistedRegistration();
      }
    } catch (_) {
      debugPrint('Unable to remove device registration.');
    }
  }

  Future<bool> requestPermission() async {
    if (!isSupported || _disposed) {
      return false;
    }

    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  Future<bool> hasPermission() async {
    if (!isSupported || _disposed) {
      return false;
    }

    final settings = await _messaging.getNotificationSettings().timeout(
      operationTimeout,
    );

    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  // Reset a registration restored from a different account.
  // Firestore rules do not allow the new account to delete
  // another user's device registration document.
  Future<void> _resetPreviousAccount(String currentUserId) async {
    final previousUserId = _registeredUserId;

    if (previousUserId == null || previousUserId == currentUserId) {
      return;
    }

    _registrationEnabled = false;
    _registrationVersion++;

    _campusAnnouncementsEnabled = false;

    await _messaging
        .unsubscribeFromTopic(campusTopic)
        .timeout(operationTimeout);

    await _messaging.unregister().timeout(operationTimeout);

    await _localNotifications.cancelAll().timeout(operationTimeout);

    await _clearPersistedRegistration();

    _registeredToken = null;
    _registeredUserId = null;

    _initialNotificationPayload = null;
  }

  Future<bool> registerDevice({bool requestNotifications = false}) async {
    if (!isSupported || _disposed) {
      return false;
    }

    final user = _auth.currentUser;

    if (user == null) {
      return false;
    }

    final userId = user.uid;

    await initialize();

    if (_auth.currentUser?.uid != userId) {
      return false;
    }

    // Remove the previous installation registration
    // before registering it for a different account.
    await _resetPreviousAccount(userId);

    if (_auth.currentUser?.uid != userId) {
      return false;
    }

    final permitted = requestNotifications
        ? await requestPermission()
        : await hasPermission();

    if (_auth.currentUser?.uid != userId) {
      return false;
    }

    if (!permitted) {
      await unregisterDevice();
      return false;
    }

    if (isRegistered && _registeredUserId == userId) {
      return true;
    }

    // Prevent overlapping registration requests.
    if (_registrationCompleter != null) {
      return false;
    }

    _registrationVersion++;

    final version = _registrationVersion;

    _registeredUserId = userId;
    _registrationEnabled = true;

    final completer = Completer<String>();

    _registrationCompleter = completer;

    try {
      // Wait for the registration operation and the
      // corresponding installation ID event.
      await Future.wait<void>([
        completer.future.timeout(registrationTimeout).then<void>((_) {}),
        _messaging.register().timeout(registrationTimeout),
      ], eagerError: true);

      return _isCurrentRegistration(userId, version) &&
          _registeredToken != null;
    } catch (_) {
      if (_registrationVersion == version) {
        _registrationEnabled = false;
        _registrationVersion++;
      }

      rethrow;
    } finally {
      if (identical(_registrationCompleter, completer)) {
        _registrationCompleter = null;
      }
    }
  }

  Future<void> _saveToken(
    String userId,
    String installationId,
    int version,
  ) async {
    if (!isValidToken(installationId)) {
      throw ArgumentError('Invalid installation ID.');
    }

    if (!_isCurrentRegistration(userId, version)) {
      throw StateError('Authentication session changed.');
    }

    // Keep the existing Firestore field names.
    // The token value represents a Firebase Installation ID.
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('device_tokens')
        .doc(installationId)
        .set({
          'token': installationId,
          'platform': 'android',
          'enabled': true,
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(operationTimeout);

    if (!_isCurrentRegistration(userId, version)) {
      if (_auth.currentUser?.uid == userId) {
        await _deleteTokenDocument(userId, installationId);
      }

      throw StateError('Authentication session changed.');
    }

    _registeredToken = installationId;
    _registeredUserId = userId;
  }

  Future<void> _deleteTokenDocument(
    String userId,
    String installationId,
  ) async {
    if (_auth.currentUser?.uid != userId) {
      throw StateError('Authentication session changed.');
    }

    if (!isValidToken(installationId)) {
      throw ArgumentError('Invalid installation ID.');
    }

    await _firestore
        .collection('users')
        .doc(userId)
        .collection('device_tokens')
        .doc(installationId)
        .delete()
        .timeout(operationTimeout);
  }

  // Remove the device registration before Firebase logout.
  Future<void> unregisterDevice() async {
    _registrationEnabled = false;
    _registrationVersion++;
    _campusAnnouncementsEnabled = false;

    if (!isSupported || _disposed) {
      return;
    }

    debugPrint('[LOGOUT] Step 1: Initializing messaging');
    await initialize();

    final completer = _registrationCompleter;

    if (completer != null && !completer.isCompleted) {
      completer.completeError(StateError('Device registration was cancelled.'));
    }

    final user = _auth.currentUser;
    final installationId = _registeredToken;
    final registrationOwner = _registeredUserId;

    // Clear notifications already displayed on this device.
    debugPrint('[LOGOUT] Step 2: Cancelling local notifications');
    await _localNotifications.cancelAll().timeout(operationTimeout);

    // Do not attempt to modify another account's documents.
    if (user != null &&
        registrationOwner == user.uid &&
        installationId != null &&
        isValidToken(installationId)) {
      debugPrint('[LOGOUT] Step 3: Deleting Firestore registration');
      await _deleteTokenDocument(user.uid, installationId);
    }

    debugPrint('[LOGOUT] Step 4: Unsubscribing from campus topic');
    await _messaging
        .unsubscribeFromTopic(campusTopic)
        .timeout(operationTimeout);

    // Invalidate the messaging installation registration.
    debugPrint('[LOGOUT] Step 5: Unregistering FCM installation');

    try {
  await _messaging.unregister().timeout(operationTimeout);

  debugPrint('[LOGOUT] FCM unregistration successful');
} catch (error, stackTrace) {
  if (kDebugMode) {
    debugPrint('[LOGOUT] FCM unregistration failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  rethrow;
}

    debugPrint('[LOGOUT] Step 6: Clearing saved registration');
    await _clearPersistedRegistration();

    _registeredToken = null;
    _registeredUserId = null;
    _initialNotificationPayload = null;
    debugPrint('[LOGOUT] Device cleanup completed');
  }

  Future<void> setCampusAnnouncementsEnabled(bool enabled) async {
    if (!isSupported || _disposed) {
      return;
    }

    if (enabled) {
      final user = _auth.currentUser;
      final version = _registrationVersion;

      if (user == null || !isRegistered || !await hasPermission()) {
        throw StateError('Enable push notifications first.');
      }

      if (!_isCurrentRegistration(user.uid, version)) {
        throw StateError('Authentication session changed.');
      }

      await _messaging.subscribeToTopic(campusTopic).timeout(operationTimeout);

      if (!_isCurrentRegistration(user.uid, version)) {
        await _messaging
            .unsubscribeFromTopic(campusTopic)
            .timeout(operationTimeout);

        throw StateError('Authentication session changed.');
      }

      _campusAnnouncementsEnabled = true;
    } else {
      _campusAnnouncementsEnabled = false;

      await _messaging
          .unsubscribeFromTopic(campusTopic)
          .timeout(operationTimeout);
    }
  }

  Future<void> showForegroundNotification(RemoteMessage message) async {
    if (!isSupported || _disposed || !isRegistered || !await hasPermission()) {
      return;
    }

    final user = _auth.currentUser;

    if (user == null) {
      return;
    }

    final version = _registrationVersion;

    final recipientId = message.data['recipientId'];

    final isCampusAnnouncement = message.data['type'] == 'campus_announcement';

    // Reject notifications intended for another account.
    if (!isCampusAnnouncement && recipientId != user.uid) {
      return;
    }

    if (isCampusAnnouncement && !_campusAnnouncementsEnabled) {
      return;
    }

    if (!_isCurrentRegistration(user.uid, version)) {
      return;
    }

    // Private notifications use generic text so sensitive
    // group activity is not displayed on the lock screen.
    final String title;
    final String body;

    if (isCampusAnnouncement) {
      title =
          message.notification?.title ??
          message.data['title']?.toString() ??
          'Campus Announcement';

      body =
          message.notification?.body ??
          message.data['body']?.toString() ??
          'You have a new campus announcement.';
    } else {
      title = 'New study activity';

      body = 'Open FocusNFlow to view your notification.';
    }

    const androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: 'Study activity notifications.',
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_notification',
      visibility: NotificationVisibility.private,
    );

    const notificationDetails = NotificationDetails(android: androidDetails);

    final notificationId =
        (message.data['notificationId'] ??
                message.messageId ??
                DateTime.now().millisecondsSinceEpoch.toString())
            .hashCode &
        0x7fffffff;

    await _localNotifications.show(
      id: notificationId,
      title: title,
      body: body,
      notificationDetails: notificationDetails,
      payload: jsonEncode(_payloadFromMessage(message)),
    );
  }

  // Retain the existing validation method for compatibility
  // with the notification tests and Firestore schema.
  static bool isValidToken(String token) {
    return token.isNotEmpty &&
        token.length <= 1024 &&
        token != '.' &&
        token != '..' &&
        token == token.trim() &&
        !RegExp(r'[\s/]').hasMatch(token);
  }

  Future<void> dispose() async {
    _disposed = true;
    _registrationEnabled = false;
    _registrationVersion++;
    _campusAnnouncementsEnabled = false;

    final completer = _registrationCompleter;

    if (completer != null && !completer.isCompleted) {
      completer.completeError(StateError('Messaging service was disposed.'));
    }

    await _registrationSubscription?.cancel();
    await _unregistrationSubscription?.cancel();
    await _messageSubscription?.cancel();
    await _messageOpenedSubscription?.cancel();

    await _notificationTaps.close();

    _registrationCompleter = null;
    _initialNotificationPayload = null;
    _initialized = false;
  }
}
