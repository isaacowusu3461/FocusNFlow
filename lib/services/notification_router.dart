import 'package:flutter/material.dart';

import '../models/notification_destination.dart';
import '../screens/chat/group_chat_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/resources/study_resources_screen.dart';
import '../screens/sessions/group_sessions_screen.dart';

class NotificationRouter {
  // Convert a verified notification destination into
  // the corresponding application screen.
  static Widget? screenForDestination(NotificationDestination destination) {
    if (destination.requiresGroupMembership &&
        !destination.hasValidGroupDestination) {
      return null;
    }

    switch (destination.type) {
      case NotificationDestinationType.studySessions:
        return GroupSessionsScreen(groupId: destination.groupId);

      case NotificationDestinationType.groupChat:
        return GroupChatScreen(groupId: destination.groupId);

      case NotificationDestinationType.studyResources:
        return StudyResourcesScreen(groupId: destination.groupId);

      case NotificationDestinationType.notificationCenter:
        return const NotificationsScreen();

      case NotificationDestinationType.campusAnnouncement:
        return null;
    }
  }

  static Future<void> showCampusAnnouncement(
    BuildContext context,
    Map<String, dynamic> payload,
  ) async {
    final title = _safeText(
      payload['title'],
      fallback: 'Campus Announcement',
      maxLength: 100,
    );

    final body = _safeText(
      payload['body'],
      fallback: 'You have a new campus announcement.',
      maxLength: 500,
    );

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(Icons.campaign_outlined),
          title: Text(title),
          content: SingleChildScrollView(child: Text(body)),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  static String _safeText(
    dynamic value, {
    required String fallback,
    required int maxLength,
  }) {
    if (value is! String || value.trim().isEmpty) {
      return fallback;
    }

    final text = value.trim();

    if (text.length > maxLength) {
      return text.substring(0, maxLength);
    }

    return text;
  }
}
