import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/notification_destination.dart';
import '../providers/auth_provider.dart';
import '../providers/messaging_provider.dart';
import '../providers/notification_lifecycle_provider.dart';
import '../providers/notification_navigation_provider.dart';
import '../providers/notification_provider.dart';
import '../services/notification_navigation_service.dart';
import '../services/notification_router.dart';

class NotificationLifecycle extends ConsumerStatefulWidget {
  final Widget child;
  final GlobalKey<NavigatorState> navigatorKey;

  const NotificationLifecycle({
    super.key,
    required this.child,
    required this.navigatorKey,
  });

  @override
  ConsumerState<NotificationLifecycle> createState() =>
      _NotificationLifecycleState();
}

class _NotificationLifecycleState extends ConsumerState<NotificationLifecycle>
    with WidgetsBindingObserver {
  String? _observedUserId;

  bool _initialized = false;
  bool _isHandlingNotification = false;

  int _sessionVersion = 0;

  StreamSubscription<Map<String, dynamic>>? _tapSubscription;

  Map<String, dynamic>? _pendingPayload;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_initialize());
      }
    });
  }

  Future<void> _initialize() async {
    final lifecycle = ref.read(notificationLifecycleServiceProvider);

    final messaging = ref.read(messagingServiceProvider);

    try {
      // Listen before initialization so notification taps
      // are not missed while the service is starting.
      _tapSubscription = messaging.notificationTaps.listen(_queueNotification);

      await lifecycle.initialize();

      if (!mounted) return;

      _initialized = true;

      final initialPayload = messaging.takeInitialNotification();

      if (initialPayload != null) {
        _pendingPayload = initialPayload;
      }

      final authState = ref.read(authStateProvider);

      if (authState.asData != null) {
        await _handleUserChange(authState.asData?.value?.uid);
      }
    } catch (_) {
      debugPrint('Notification lifecycle initialization failed.');
    }
  }

  void _queueNotification(Map<String, dynamic> payload) {
    if (!mounted) return;

    _pendingPayload = Map<String, dynamic>.from(payload);

    if (_initialized) {
      unawaited(_processPendingNotification());
    }
  }

  Future<void> _handleUserChange(String? userId) async {
    if (!mounted || !_initialized) return;

    final lifecycle = ref.read(notificationLifecycleServiceProvider);

    final previousUserId = _observedUserId;

    if (previousUserId != userId) {
      _sessionVersion++;

      _observedUserId = userId;

      // Remove routes belonging to the previous account.
      if (previousUserId != null) {
        _pendingPayload = null;

        widget.navigatorKey.currentState?.popUntil((route) => route.isFirst);
      }

      if (userId == null) {
        lifecycle.clearSession();
      }
    }

    if (userId != null && previousUserId != userId) {
      await lifecycle.activateUser(userId);
    }

    if (mounted) {
      await _processPendingNotification();
    }
  }

  bool _isCurrentSession(String? userId, int version) {
    return mounted &&
        version == _sessionVersion &&
        ref.read(authServiceProvider).currentUser?.uid == userId;
  }

  void _showMessage(String message) {
    final navigatorContext = widget.navigatorKey.currentContext;

    if (navigatorContext == null || !navigatorContext.mounted) {
      return;
    }

    ScaffoldMessenger.maybeOf(navigatorContext)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _processPendingNotification() async {
    if (!mounted ||
        !_initialized ||
        _isHandlingNotification ||
        _pendingPayload == null) {
      return;
    }

    final authState = ref.read(authStateProvider);

    // Wait until Firebase has restored authentication.
    if (authState.asData == null) {
      return;
    }

    final user = authState.asData?.value;

    final payload = _pendingPayload!;

    final isCampusAnnouncement = payload['type'] == 'campus_announcement';

    if (!isCampusAnnouncement && user == null) {
      // Retain the payload until authentication completes.
      return;
    }

    if (!isCampusAnnouncement && payload['recipientId'] != user?.uid) {
      _pendingPayload = null;
      return;
    }

    final navigator = widget.navigatorKey.currentState;

    if (navigator == null || !navigator.mounted) {
      return;
    }

    final userId = user?.uid;
    final version = _sessionVersion;

    _pendingPayload = null;
    _isHandlingNotification = true;

    try {
      final destination = await ref
          .read(notificationNavigationServiceProvider)
          .resolvePayload(payload);

      if (!_isCurrentSession(userId, version)) {
        return;
      }

      if (destination.type == NotificationDestinationType.campusAnnouncement) {
        final navigatorContext = widget.navigatorKey.currentContext;

        if (navigatorContext != null && navigatorContext.mounted) {
          await NotificationRouter.showCampusAnnouncement(
            navigatorContext,
            payload,
          );
        }

        return;
      }

      if (userId == null || !destination.belongsTo(userId)) {
        return;
      }

      // Mark the verified notification as read.
      if (destination.notificationId.isNotEmpty) {
        try {
          await ref
              .read(notificationServiceProvider)
              .markAsRead(destination.notificationId);
        } catch (_) {
          // A read-status failure should not prevent
          // access to an otherwise authorized destination.
          debugPrint('Unable to update notification read status.');
        }
      }

      if (!_isCurrentSession(userId, version)) {
        return;
      }

      final screen = NotificationRouter.screenForDestination(destination);

      if (screen == null) {
        _showMessage('This notification destination is unavailable.');

        return;
      }

      final currentNavigator = widget.navigatorKey.currentState;

      if (currentNavigator == null || !currentNavigator.mounted) {
        return;
      }

      // Avoid stacking unrelated notification destinations.
      currentNavigator.popUntil((route) => route.isFirst);

      unawaited(
        currentNavigator.push<void>(
          MaterialPageRoute<void>(builder: (_) => screen),
        ),
      );
    } catch (error) {
      if (_isCurrentSession(userId, version)) {
        _showMessage(NotificationNavigationService.errorMessage(error));
      }
    } finally {
      _isHandlingNotification = false;

      if (mounted && _pendingPayload != null) {
        unawaited(_processPendingNotification());
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !_initialized || !mounted) {
      return;
    }

    unawaited(_refreshRegistration());
    unawaited(_processPendingNotification());
  }

  Future<void> _refreshRegistration() async {
    final user = ref.read(authStateProvider).asData?.value;

    if (user == null) return;

    final lifecycle = ref.read(notificationLifecycleServiceProvider);

    if (lifecycle.isSigningOut) return;

    await lifecycle.activateUser(user.uid);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authStateProvider, (previous, next) {
      next.whenData((user) {
        unawaited(_handleUserChange(user?.uid));
      });
    });

    return widget.child;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    final subscription = _tapSubscription;

    if (subscription != null) {
      unawaited(subscription.cancel());
    }

    _pendingPayload = null;

    super.dispose();
  }
}
