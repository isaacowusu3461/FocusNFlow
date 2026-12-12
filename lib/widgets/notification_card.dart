import 'package:flutter/material.dart';

import '../models/app_notification.dart';

class NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;
  final VoidCallback? onMarkAsRead;

  const NotificationCard({
    super.key,
    required this.notification,
    required this.onTap,
    this.onMarkAsRead,
  });

  static IconData iconForType(AppNotificationType type) {
    switch (type) {
      case AppNotificationType.sessionInvitation:
        return Icons.event_available_outlined;

      case AppNotificationType.sessionRevised:
        return Icons.edit_calendar_outlined;

      case AppNotificationType.sessionCancelled:
        return Icons.event_busy_outlined;

      case AppNotificationType.groupMessage:
        return Icons.chat_bubble_outline;

      case AppNotificationType.resourceShared:
        return Icons.folder_copy_outlined;

      case AppNotificationType.campusAnnouncement:
        return Icons.campaign_outlined;

      case AppNotificationType.unknown:
        return Icons.notifications_outlined;
    }
  }

  static Color colorForType(AppNotificationType type) {
    switch (type) {
      case AppNotificationType.sessionInvitation:
        return const Color(0xFF2563EB);

      case AppNotificationType.sessionRevised:
        return const Color(0xFFD97706);

      case AppNotificationType.sessionCancelled:
        return const Color(0xFFDC2626);

      case AppNotificationType.groupMessage:
        return const Color(0xFF7C3AED);

      case AppNotificationType.resourceShared:
        return const Color(0xFF059669);

      case AppNotificationType.campusAnnouncement:
        return const Color(0xFF0891B2);

      case AppNotificationType.unknown:
        return const Color(0xFF64748B);
    }
  }

  static String formatTimestamp(DateTime? timestamp, {DateTime? now}) {
    if (timestamp == null) {
      return 'Just now';
    }

    final currentTime = now ?? DateTime.now();
    final difference = currentTime.difference(timestamp);

    if (difference.isNegative || difference.inMinutes < 1) {
      return 'Just now';
    }

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    }

    if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    }

    if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    }

    final date = timestamp.toLocal();

    return '${date.month}/${date.day}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final color = colorForType(notification.type);
    final theme = Theme.of(context);

    return Card(
      key: ValueKey('notification_${notification.id}'),
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: notification.isUnread
          ? theme.colorScheme.primaryContainer.withValues(alpha: 0.35)
          : theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: notification.isUnread
              ? theme.colorScheme.primary.withValues(alpha: 0.25)
              : theme.colorScheme.outlineVariant,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(iconForType(notification.type), color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.typeLabel,
                            style: TextStyle(
                              color: color,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (notification.isUnread)
                          Semantics(
                            label: 'Unread notification',
                            child: Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      notification.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: notification.isUnread
                            ? FontWeight.bold
                            : FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(notification.body, style: theme.textTheme.bodyMedium),
                    if (notification.groupName.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        notification.groupName,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            formatTimestamp(notification.createdAt),
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                        if (notification.isUnread && onMarkAsRead != null)
                          TextButton(
                            key: ValueKey('mark_read_${notification.id}'),
                            onPressed: onMarkAsRead,
                            child: const Text('Mark as read'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
