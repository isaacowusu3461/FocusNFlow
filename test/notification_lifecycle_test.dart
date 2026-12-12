import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:focusnflow/services/messaging_service.dart';
import 'package:focusnflow/services/notification_lifecycle_service.dart';

class MockMessagingService extends Mock implements MessagingService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockMessagingService messaging;
  late NotificationLifecycleService lifecycle;

  const studentA = 'student-a';
  const studentB = 'student-b';

  setUp(() {
    // Each test starts with isolated local preferences.
    SharedPreferences.setMockInitialValues({});

    messaging = MockMessagingService();

    when(() => messaging.isSupported).thenReturn(true);

    when(() => messaging.initialize()).thenAnswer((_) async {});

    when(() => messaging.hasPermission()).thenAnswer((_) async => true);

    when(
      () => messaging.registerDevice(
        requestNotifications: any(named: 'requestNotifications'),
      ),
    ).thenAnswer((_) async => true);

    when(() => messaging.unregisterDevice()).thenAnswer((_) async {});

    when(() => messaging.setCampusAnnouncementsEnabled(any()))
        .thenAnswer((_) async {});

    lifecycle = NotificationLifecycleService(messagingService: messaging);
  });

  group('Notification lifecycle management', () {
    test('T21: Initial lifecycle state is correct', () {
      expect(lifecycle.activeUserId, isNull);
      expect(lifecycle.deviceRegistered, isFalse);
      expect(lifecycle.notificationsEnabled, isTrue);
      expect(lifecycle.campusAnnouncementsEnabled, isFalse);
      expect(lifecycle.isSigningOut, isFalse);
    });

    test('T22: Supported device initializes messaging', () async {
      await lifecycle.initialize();

      verify(() => messaging.initialize()).called(1);
    });

    test('T23: Unsupported device skips initialization', () async {
      when(() => messaging.isSupported).thenReturn(false);

      await lifecycle.initialize();

      verifyNever(() => messaging.initialize());
    });

    test('T24: Activating a user registers the device', () async {
      final result = await lifecycle.activateUser(studentA);

      expect(result, isTrue);
      expect(lifecycle.activeUserId, studentA);
      expect(lifecycle.deviceRegistered, isTrue);

      verify(() => messaging.registerDevice()).called(1);
    });

    test('T25: Automatic registration does not request permission', () async {
      await lifecycle.activateUser(studentA);

      verify(() => messaging.registerDevice(requestNotifications: false))
          .called(1);

      verifyNever(() => messaging.registerDevice(requestNotifications: true));
    });

    test('T26: Failed registration returns false safely', () async {
      when(() => messaging.registerDevice())
          .thenThrow(StateError('Registration failed'));

      final result = await lifecycle.activateUser(studentA);

      expect(result, isFalse);
      expect(lifecycle.deviceRegistered, isFalse);
    });

    test('T27: Empty user ID cannot activate registration', () async {
      final result = await lifecycle.activateUser('');

      expect(result, isFalse);
      expect(lifecycle.activeUserId, isNull);

      verifyNever(() => messaging.registerDevice());
    });

    test('T28: Explicit enabling requests notification permission', () async {
      await lifecycle.activateUser(studentA);

      final result = await lifecycle.enableNotifications();

      expect(result, isTrue);
      expect(lifecycle.notificationsEnabled, isTrue);

      verify(() => messaging.registerDevice(requestNotifications: true))
          .called(1);
    });

    test('T29: Denied permission does not register the device', () async {
      await lifecycle.activateUser(studentA);

      when(() => messaging.registerDevice(requestNotifications: true))
          .thenAnswer((_) async => false);

      final result = await lifecycle.enableNotifications();

      expect(result, isFalse);
      expect(lifecycle.deviceRegistered, isFalse);
    });

    test('T30: Disabling notifications unregisters the device', () async {
      await lifecycle.activateUser(studentA);

      await lifecycle.disableNotifications();

      expect(lifecycle.notificationsEnabled, isFalse);
      expect(lifecycle.deviceRegistered, isFalse);
      expect(lifecycle.campusAnnouncementsEnabled, isFalse);

      verify(() => messaging.unregisterDevice()).called(1);
    });

    test('T31: Disabled preference is saved locally', () async {
      await lifecycle.activateUser(studentA);
      await lifecycle.disableNotifications();

      final preferences = await SharedPreferences.getInstance();

      expect(preferences.getBool('notifications_enabled_$studentA'), isFalse);

      expect(
        preferences.getBool('campus_announcements_enabled_$studentA'),
        isFalse,
      );
    });

    test('T32: Disabled preference survives service recreation', () async {
      await lifecycle.activateUser(studentA);
      await lifecycle.disableNotifications();

      final restartedLifecycle = NotificationLifecycleService(
        messagingService: messaging,
      );

      final result = await restartedLifecycle.activateUser(studentA);

      expect(result, isFalse);
      expect(restartedLifecycle.notificationsEnabled, isFalse);
      expect(restartedLifecycle.deviceRegistered, isFalse);
    });

    test('T33: Notification preferences are isolated by account', () async {
      await lifecycle.activateUser(studentA);
      await lifecycle.disableNotifications();

      lifecycle.clearSession();

      await lifecycle.activateUser(studentB);

      expect(lifecycle.activeUserId, studentB);
      expect(lifecycle.notificationsEnabled, isTrue);

      final preferences = await SharedPreferences.getInstance();

      expect(preferences.getBool('notifications_enabled_$studentA'), isFalse);
    });

    test('T34: Campus announcements are disabled by default', () async {
      await lifecycle.activateUser(studentA);

      expect(lifecycle.campusAnnouncementsEnabled, isFalse);

      verify(() => messaging.setCampusAnnouncementsEnabled(false)).called(1);
    });

    test('T35: Registered user can enable campus announcements', () async {
      await lifecycle.activateUser(studentA);

      final result = await lifecycle.setCampusAnnouncementsEnabled(true);

      expect(result, isTrue);
      expect(lifecycle.campusAnnouncementsEnabled, isTrue);

      final preferences = await SharedPreferences.getInstance();

      expect(
        preferences.getBool('campus_announcements_enabled_$studentA'),
        isTrue,
      );

      verify(() => messaging.setCampusAnnouncementsEnabled(true)).called(1);
    });

    test('T36: Campus opt-in requires push registration', () async {
      await lifecycle.activateUser(studentA);
      await lifecycle.disableNotifications();

      final result = await lifecycle.setCampusAnnouncementsEnabled(true);

      expect(result, isFalse);
      expect(lifecycle.campusAnnouncementsEnabled, isFalse);

      verifyNever(() => messaging.setCampusAnnouncementsEnabled(true));
    });

    test('T37: Logout preparation unregisters the device', () async {
      await lifecycle.activateUser(studentA);

      await lifecycle.prepareForLogout();

      expect(lifecycle.isSigningOut, isTrue);
      expect(lifecycle.deviceRegistered, isFalse);
      expect(lifecycle.campusAnnouncementsEnabled, isFalse);

      verify(() => messaging.unregisterDevice()).called(1);
    });

    test('T38: Failed logout cleanup releases the logout lock', () async {
      await lifecycle.activateUser(studentA);

      when(() => messaging.unregisterDevice())
          .thenThrow(StateError('Cleanup failed'));

      await expectLater(lifecycle.prepareForLogout(), throwsStateError);

      expect(lifecycle.isSigningOut, isFalse);
      expect(lifecycle.activeUserId, studentA);
    });

    test('T39: Clearing session preserves saved preferences', () async {
      await lifecycle.activateUser(studentA);
      await lifecycle.disableNotifications();

      lifecycle.clearSession();

      expect(lifecycle.activeUserId, isNull);
      expect(lifecycle.deviceRegistered, isFalse);
      expect(lifecycle.isSigningOut, isFalse);

      final preferences = await SharedPreferences.getInstance();

      expect(preferences.getBool('notifications_enabled_$studentA'), isFalse);
    });

    test('T40: Logout invalidates an in-progress registration', () async {
      final registrationStarted = Completer<void>();
      final registrationResult = Completer<bool>();

      when(() => messaging.registerDevice()).thenAnswer((_) {
        registrationStarted.complete();

        return registrationResult.future;
      });

      // Begin registration but do not let it finish yet.
      final activation = lifecycle.activateUser(studentA);

      await registrationStarted.future;

      // Logout must invalidate the registration session
      // before waiting for the queued operation.
      final logout = lifecycle.prepareForLogout();

      expect(lifecycle.isSigningOut, isTrue);

      registrationResult.complete(true);

      expect(await activation, isFalse);

      await logout;

      expect(lifecycle.deviceRegistered, isFalse);
      expect(lifecycle.isSigningOut, isTrue);

      verify(() => messaging.unregisterDevice()).called(1);

      lifecycle.clearSession();

      expect(lifecycle.activeUserId, isNull);
      expect(lifecycle.isSigningOut, isFalse);
    });
  });
}
