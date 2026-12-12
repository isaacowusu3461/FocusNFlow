import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/app_notification.dart';
import 'package:focusnflow/models/notification_destination.dart';
import 'package:focusnflow/services/notification_navigation_service.dart';

void main() {
  NotificationDestination createDestination({
    NotificationDestinationType type = NotificationDestinationType.groupChat,
    String recipientId = 'student-a',
    String notificationId = 'notification-1',
    String groupId = 'group-1',
    String targetId = 'message-1',
  }) {
    return NotificationDestination(
      type: type,
      recipientId: recipientId,
      notificationId: notificationId,
      groupId: groupId,
      targetId: targetId,
    );
  }

  group('Notification destination validation', () {
    test('T1: Group chat requires group membership', () {
      final destination = createDestination();

      expect(destination.requiresGroupMembership, isTrue);
    });

    test('T2: Study sessions require group membership', () {
      final destination = createDestination(
        type: NotificationDestinationType.studySessions,
      );

      expect(destination.requiresGroupMembership, isTrue);
    });

    test('T3: Study resources require group membership', () {
      final destination = createDestination(
        type: NotificationDestinationType.studyResources,
      );

      expect(destination.requiresGroupMembership, isTrue);
    });

    test('T4: Notification center requires authentication', () {
      final destination = createDestination(
        type: NotificationDestinationType.notificationCenter,
      );

      expect(destination.requiresAuthentication, isTrue);
      expect(destination.requiresGroupMembership, isFalse);
    });

    test('T5: Public announcements do not require authentication', () {
      final destination = createDestination(
        type: NotificationDestinationType.campusAnnouncement,
      );

      expect(destination.requiresAuthentication, isFalse);
      expect(destination.requiresGroupMembership, isFalse);
    });

    test('T6: Valid group destination is accepted', () {
      final destination = createDestination();

      expect(destination.hasValidGroupDestination, isTrue);
    });

    test('T7: Missing group ID is rejected', () {
      final destination = createDestination(groupId: '');

      expect(destination.hasValidGroupDestination, isFalse);
    });

    test('T8: Missing target ID is rejected', () {
      final destination = createDestination(targetId: '');

      expect(destination.hasValidGroupDestination, isFalse);
    });

    test('T9: Missing notification ID is rejected', () {
      final destination = createDestination(notificationId: '');

      expect(destination.hasValidGroupDestination, isFalse);
    });

    test('T10: Correct recipient owns the destination', () {
      final destination = createDestination();

      expect(destination.belongsTo('student-a'), isTrue);
    });

    test('T11: Different recipient cannot own the destination', () {
      final destination = createDestination();

      expect(destination.belongsTo('student-b'), isFalse);
      expect(destination.belongsTo(''), isFalse);
    });

    test('T12: Invalid document identifiers are rejected', () {
      final invalidIdentifiers = [
        '',
        '.',
        '..',
        'group/123',
        'group 123',
        ' group',
        'group\n123',
        List.filled(1025, 'a').join(),
      ];

      for (final identifier in invalidIdentifiers) {
        expect(
          NotificationDestination.isValidIdentifier(identifier),
          isFalse,
          reason: 'Identifier should be rejected: $identifier',
        );
      }

      expect(NotificationDestination.isValidIdentifier('group-123'), isTrue);
    });
  });

  group('Secure notification navigation', () {
    test('T13: All session notifications map to study sessions', () {
      final types = [
        AppNotificationType.sessionInvitation,
        AppNotificationType.sessionRevised,
        AppNotificationType.sessionCancelled,
      ];

      for (final type in types) {
        expect(
          NotificationNavigationService.destinationForType(type),
          NotificationDestinationType.studySessions,
        );
      }
    });

    test('T14: Group messages map to group chat', () {
      expect(
        NotificationNavigationService.destinationForType(
          AppNotificationType.groupMessage,
        ),
        NotificationDestinationType.groupChat,
      );
    });

    test('T15: Shared resources map to study resources', () {
      expect(
        NotificationNavigationService.destinationForType(
          AppNotificationType.resourceShared,
        ),
        NotificationDestinationType.studyResources,
      );
    });

    test('T16: Public announcements map to announcement destination', () {
      expect(
        NotificationNavigationService.destinationForType(
          AppNotificationType.campusAnnouncement,
        ),
        NotificationDestinationType.campusAnnouncement,
      );
    });

    test('T17: Unknown notification type uses safe fallback', () {
      expect(
        NotificationNavigationService.destinationForType(
          AppNotificationType.unknown,
        ),
        NotificationDestinationType.notificationCenter,
      );
    });

    test('T18: Valid private notification payload is accepted', () {
      final payload = <String, dynamic>{
        'notificationId': 'notification-1',
        'recipientId': 'student-a',
        'type': 'group_message',
      };

      expect(
        NotificationNavigationService.isValidPrivatePayload(
          payload,
          'student-a',
        ),
        isTrue,
      );
    });

    test('T19: Unauthorized and malformed payloads are rejected', () {
      final invalidPayloads = <Map<String, dynamic>>[
        {'notificationId': 'notification-1', 'recipientId': 'student-b'},
        {'notificationId': '', 'recipientId': 'student-a'},
        {'notificationId': '../notification-1', 'recipientId': 'student-a'},
        {'notificationId': 123, 'recipientId': 'student-a'},
        {'notificationId': 'notification-1'},
        {},
      ];

      for (final payload in invalidPayloads) {
        expect(
          NotificationNavigationService.isValidPrivatePayload(
            payload,
            'student-a',
          ),
          isFalse,
        );
      }
    });

    test('T20: Group membership validation rejects nonmembers', () {
      expect(
        NotificationNavigationService.hasGroupMembership([
          'student-a',
          'student-b',
        ], 'student-a'),
        isTrue,
      );

      expect(
        NotificationNavigationService.hasGroupMembership([
          'student-b',
        ], 'student-a'),
        isFalse,
      );

      expect(
        NotificationNavigationService.hasGroupMembership([], 'student-a'),
        isFalse,
      );

      expect(
        NotificationNavigationService.hasGroupMembership(null, 'student-a'),
        isFalse,
      );

      expect(
        NotificationNavigationService.hasGroupMembership(
          'student-a',
          'student-a',
        ),
        isFalse,
      );
    });
  });
}
