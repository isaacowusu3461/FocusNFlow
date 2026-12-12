import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_notification.dart';
import '../services/notification_service.dart';
import 'auth_provider.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final notificationsProvider = StreamProvider.autoDispose<List<AppNotification>>(
  (ref) {
    final user = ref.watch(authStateProvider).asData?.value;

    if (user == null) {
      return Stream.value(<AppNotification>[]);
    }

    return ref.watch(notificationServiceProvider).watchNotifications();
  },
);

final unreadNotificationCountProvider = StreamProvider.autoDispose<int>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;

  if (user == null) {
    return Stream.value(0);
  }

  return ref.watch(notificationServiceProvider).watchUnreadCount();
});
