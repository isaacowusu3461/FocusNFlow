import 'package:flutter/material.dart';

class NotificationBadge extends StatelessWidget {
  final int unreadCount;
  final VoidCallback onPressed;

  const NotificationBadge({
    super.key,
    required this.unreadCount,
    required this.onPressed,
  });

  String get badgeLabel {
    return unreadCount > 99 ? '99+' : unreadCount.toString();
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('notification_badge_button'),
      tooltip: unreadCount > 0
          ? 'Notifications ($unreadCount unread)'
          : 'Notifications',
      onPressed: onPressed,
      icon: Badge(
        isLabelVisible: unreadCount > 0,
        label: Text(badgeLabel, key: const Key('notification_badge_count')),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}
