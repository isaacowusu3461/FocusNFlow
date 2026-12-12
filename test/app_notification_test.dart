import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/app_notification.dart';
import 'package:focusnflow/services/messaging_service.dart';
import 'package:focusnflow/services/notification_service.dart';

AppNotification createNotification({
  String id = 'notification1',
  String recipientId = 'user1',
  String groupId = 'group1',
  String targetId = 'target1',
  String title = 'Study Session',
  String body = 'You have a new invitation.',
  AppNotificationType type = AppNotificationType.sessionInvitation,
  bool isRead = false,
  DateTime? createdAt,
}) {
  return AppNotification(
    id: id,
    recipientId: recipientId,
    groupId: groupId,
    groupName: 'Mobile Development',
    type: type,
    title: title,
    body: body,
    targetId: targetId,
    actorId: 'user2',
    eventId: 'event1',
    isRead: isRead,
    createdAt: createdAt,
  );
}

void main() {
  group('Notification model', () {
    test('T1: Session invitation type is parsed', () {
      expect(
        AppNotification.parseType('session_invitation'),
        AppNotificationType.sessionInvitation,
      );
    });

    test('T2: Session revision type is parsed', () {
      expect(
        AppNotification.parseType('session_revised'),
        AppNotificationType.sessionRevised,
      );
    });

    test('T3: Session cancellation type is parsed', () {
      expect(
        AppNotification.parseType('session_cancelled'),
        AppNotificationType.sessionCancelled,
      );
    });

    test('T4: Group message type is parsed', () {
      expect(
        AppNotification.parseType('group_message'),
        AppNotificationType.groupMessage,
      );
    });

    test('T5: Shared resource type is parsed', () {
      expect(
        AppNotification.parseType('resource_shared'),
        AppNotificationType.resourceShared,
      );
    });

    test('T6: Campus announcement type is parsed', () {
      expect(
        AppNotification.parseType('campus_announcement'),
        AppNotificationType.campusAnnouncement,
      );
    });

    test('T7: Unsupported type becomes unknown', () {
      expect(AppNotification.parseType('invalid'), AppNotificationType.unknown);
    });

    test('T8: Empty type becomes unknown', () {
      expect(AppNotification.parseType(''), AppNotificationType.unknown);
    });

    test('T9: Notification is created from Firestore data', () {
      final date = DateTime(2026, 12, 12, 10);

      final notification = AppNotification.fromMap('notification1', {
        'recipientId': 'user1',
        'groupId': 'group1',
        'groupName': 'Mobile Development',
        'type': 'group_message',
        'title': 'New Group Message',
        'body': 'A member sent a message.',
        'targetId': 'message1',
        'actorId': 'user2',
        'eventId': 'event1',
        'isRead': false,
        'createdAt': Timestamp.fromDate(date),
      });

      expect(notification.id, 'notification1');
      expect(notification.recipientId, 'user1');
      expect(notification.groupId, 'group1');
      expect(notification.type, AppNotificationType.groupMessage);
      expect(notification.createdAt, date);
      expect(notification.isUnread, isTrue);
    });

    test('T10: Missing fields receive default values', () {
      final notification = AppNotification.fromMap('n1', {});

      expect(notification.title, 'Notification');
      expect(notification.recipientId, isEmpty);
      expect(notification.type, AppNotificationType.unknown);
      expect(notification.createdAt, isNull);
      expect(notification.isRead, isFalse);
    });

    test('T11: Read timestamp is parsed correctly', () {
      final date = DateTime(2026, 12, 12, 11);

      final notification = AppNotification.fromMap('n1', {
        'isRead': true,
        'readAt': Timestamp.fromDate(date),
      });

      expect(notification.isRead, isTrue);
      expect(notification.readAt, date);
    });

    test('T12: New notification is unread', () {
      expect(createNotification().isUnread, isTrue);
    });

    test('T13: Read notification is not unread', () {
      expect(createNotification(isRead: true).isUnread, isFalse);
    });

    test('T14: Session notifications are recognized', () {
      for (final type in [
        AppNotificationType.sessionInvitation,
        AppNotificationType.sessionRevised,
        AppNotificationType.sessionCancelled,
      ]) {
        expect(createNotification(type: type).isSessionNotification, isTrue);
      }
    });

    test('T15: Group message is not a session notification', () {
      expect(
        createNotification(type: AppNotificationType.groupMessage)
            .isSessionNotification,
        isFalse,
      );
    });

    test('T16: Group notifications support navigation', () {
      expect(createNotification().canNavigate, isTrue);
    });

    test('T17: Missing group ID prevents navigation', () {
      expect(createNotification(groupId: '').canNavigate, isFalse);
    });

    test('T18: Missing target ID prevents navigation', () {
      expect(createNotification(targetId: '').canNavigate, isFalse);
    });

    test('T19: Unknown notifications cannot navigate', () {
      expect(
        createNotification(type: AppNotificationType.unknown).canNavigate,
        isFalse,
      );
    });

    test('T20: Campus announcements are not private groups', () {
      expect(
        createNotification(type: AppNotificationType.campusAnnouncement)
            .isGroupNotification,
        isFalse,
      );
    });

    test('T21: Recipient ownership is recognized', () {
      expect(createNotification().belongsTo('user1'), isTrue);
    });

    test('T22: Incorrect recipient is rejected', () {
      expect(createNotification().belongsTo('user2'), isFalse);
    });

    test('T23: Empty recipient lookup is rejected', () {
      expect(createNotification(recipientId: '').belongsTo(''), isFalse);
    });

    test('T24: Notification labels are available', () {
      for (final type in AppNotificationType.values) {
        expect(createNotification(type: type).typeLabel, isNotEmpty);
      }
    });

    test('T25: Newer notifications appear first', () {
      final older = createNotification(
        id: 'older',
        createdAt: DateTime(2026, 12, 11),
      );

      final newer = createNotification(
        id: 'newer',
        createdAt: DateTime(2026, 12, 12),
      );

      final notifications = [older, newer]..sort(AppNotification.compare);

      expect(notifications.first.id, 'newer');
    });

    test('T26: Equal timestamps use stable ID ordering', () {
      final date = DateTime(2026, 12, 12);

      final notifications = [
        createNotification(id: 'b', createdAt: date),
        createNotification(id: 'a', createdAt: date),
      ]..sort(AppNotification.compare);

      expect(notifications.first.id, 'a');
    });

    test('T27: Missing timestamps appear after valid dates', () {
      final notifications = [
        createNotification(id: 'missing'),
        createNotification(id: 'valid', createdAt: DateTime(2026, 12, 12)),
      ]..sort(AppNotification.compare);

      expect(notifications.first.id, 'valid');
    });
  });

  group('Notification filtering', () {
    final notifications = [
      createNotification(id: 'n1', title: 'Session Invitation'),
      createNotification(
        id: 'n2',
        title: 'New Group Message',
        type: AppNotificationType.groupMessage,
        isRead: true,
      ),
      createNotification(
        id: 'n3',
        title: 'New Resource',
        body: 'Flutter lecture notes',
        type: AppNotificationType.resourceShared,
      ),
    ];

    test('T28: Default filter returns all notifications', () {
      expect(
        NotificationService.filterNotifications(notifications),
        hasLength(3),
      );
    });

    test('T29: Unread filter excludes read notifications', () {
      final results = NotificationService.filterNotifications(
        notifications,
        unreadOnly: true,
      );

      expect(results, hasLength(2));
      expect(results.every((item) => item.isUnread), isTrue);
    });

    test('T30: Notification type filter works', () {
      final results = NotificationService.filterNotifications(
        notifications,
        type: AppNotificationType.groupMessage,
      );

      expect(results.single.id, 'n2');
    });

    test('T31: Search matches notification titles', () {
      final results = NotificationService.filterNotifications(
        notifications,
        search: 'resource',
      );

      expect(results.single.id, 'n3');
    });

    test('T32: Search matches notification bodies', () {
      final results = NotificationService.filterNotifications(
        notifications,
        search: 'lecture notes',
      );

      expect(results.single.id, 'n3');
    });

    test('T33: Search ignores case and extra spaces', () {
      final results = NotificationService.filterNotifications(
        notifications,
        search: '  GROUP MESSAGE  ',
      );

      expect(results.single.id, 'n2');
    });

    test('T34: Search matches group names', () {
      final results = NotificationService.filterNotifications(
        notifications,
        search: 'mobile development',
      );

      expect(results, hasLength(3));
    });

    test('T35: Combined filters are supported', () {
      final results = NotificationService.filterNotifications(
        notifications,
        unreadOnly: true,
        type: AppNotificationType.resourceShared,
        search: 'flutter',
      );

      expect(results.single.id, 'n3');
    });

    test('T36: Unmatched search returns empty results', () {
      final results = NotificationService.filterNotifications(
        notifications,
        search: 'unrelated search',
      );

      expect(results, isEmpty);
    });
  });

  group('Device token validation', () {
    test('T37: Valid device token is accepted', () {
      expect(MessagingService.isValidToken('abc123:device_token'), isTrue);
    });

    test('T38: Empty token is rejected', () {
      expect(MessagingService.isValidToken(''), isFalse);
    });

    test('T39: Tokens with whitespace are rejected', () {
      expect(MessagingService.isValidToken('invalid token'), isFalse);
    });

    test('T40: Invalid path and oversized tokens are rejected', () {
      expect(MessagingService.isValidToken('invalid/token'), isFalse);

      expect(
        MessagingService.isValidToken(List.filled(1025, 'a').join()),
        isFalse,
      );
    });
  });
}
