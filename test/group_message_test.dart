import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/group_message.dart';
import 'package:focusnflow/services/message_service.dart';

void main() {
  final baseTime = DateTime.utc(2026, 12, 10, 14);

  GroupMessage makeMessage({
    String id = 'message-a',
    String senderId = 'student-a',
    String text = 'Hello everyone',
    bool isDeleted = false,
    bool pending = false,
    DateTime? createdAt,
    DateTime? clientCreatedAt,
  }) {
    return GroupMessage(
      id: id,
      senderId: senderId,
      senderName: 'Test Student',
      text: text,
      createdAt: createdAt,
      clientCreatedAt: clientCreatedAt ?? baseTime,
      isDeleted: isDeleted,
      hasPendingWrites: pending,
    );
  }

  group('Message validation', () {
    test('Valid message is accepted', () {
      expect(MessageService.validateMessage('Hello'), isNull);
    });

    test('Null message is rejected', () {
      expect(MessageService.validateMessage(null), isNotNull);
    });

    test('Empty message is rejected', () {
      expect(MessageService.validateMessage(''), isNotNull);
    });

    test('Whitespace-only message is rejected', () {
      expect(MessageService.validateMessage('  \n\t  '), isNotNull);
    });

    test('Message with 1000 characters is accepted', () {
      final text = List.filled(1000, 'a').join();

      expect(MessageService.validateMessage(text), isNull);
    });

    test('Message exceeding 1000 characters is rejected', () {
      final text = List.filled(1001, 'a').join();

      expect(MessageService.validateMessage(text), isNotNull);
    });

    test('Message with surrounding spaces is accepted', () {
      expect(MessageService.validateMessage('  Hello  '), isNull);
    });
  });

  group('Message model', () {
    test('Message is created from Firestore data', () {
      final message = GroupMessage.fromMap('message-1', {
        'senderId': 'student-a',
        'senderName': 'Test Student',
        'text': 'Hello',
        'createdAt': Timestamp.fromDate(baseTime),
        'clientCreatedAt': Timestamp.fromDate(baseTime),
        'isDeleted': false,
        'deletedAt': null,
        'deletedBy': null,
      });

      expect(message.id, 'message-1');
      expect(message.senderId, 'student-a');
      expect(message.senderName, 'Test Student');
      expect(message.text, 'Hello');
      expect(message.isDeleted, isFalse);
    });

    test('Server timestamp is preferred', () {
      final serverTime = baseTime.add(const Duration(seconds: 10));

      final message = makeMessage(createdAt: serverTime);

      expect(message.displayTime, serverTime);
    });

    test('Client timestamp is used for pending messages', () {
      final message = makeMessage(pending: true);

      expect(message.displayTime, baseTime);
    });

    test('Pending metadata is preserved', () {
      final message = GroupMessage.fromMap('message-1', {
        'senderId': 'student-a',
        'senderName': 'Test Student',
        'text': 'Offline message',
        'clientCreatedAt': Timestamp.fromDate(baseTime),
      }, hasPendingWrites: true);

      expect(message.hasPendingWrites, isTrue);
      expect(message.createdAt, isNull);
    });

    test('Own message is identified correctly', () {
      expect(makeMessage().isMine('student-a'), isTrue);
    });

    test('Another student message is identified correctly', () {
      expect(makeMessage().isMine('student-b'), isFalse);
    });

    test('Normal message displays its original text', () {
      expect(makeMessage().displayText, 'Hello everyone');
    });

    test('Deleted message displays placeholder', () {
      expect(
        makeMessage(isDeleted: true).displayText,
        'This message was deleted.',
      );
    });
  });

  group('Message deletion permissions', () {
    test('Sender can delete their own message', () {
      expect(
        makeMessage().canDelete(
          userId: 'student-a',
          ownerId: 'owner',
          isMember: true,
        ),
        isTrue,
      );
    });

    test('Group owner can moderate messages', () {
      expect(
        makeMessage().canDelete(
          userId: 'owner',
          ownerId: 'owner',
          isMember: true,
        ),
        isTrue,
      );
    });

    test('Other members cannot delete a message', () {
      expect(
        makeMessage().canDelete(
          userId: 'student-b',
          ownerId: 'owner',
          isMember: true,
        ),
        isFalse,
      );
    });

    test('Removed sender cannot delete a message', () {
      expect(
        makeMessage().canDelete(
          userId: 'student-a',
          ownerId: 'owner',
          isMember: false,
        ),
        isFalse,
      );
    });

    test('Non-member owner cannot delete a message', () {
      expect(
        makeMessage().canDelete(
          userId: 'owner',
          ownerId: 'owner',
          isMember: false,
        ),
        isFalse,
      );
    });

    test('Deleted message cannot be deleted again', () {
      expect(
        makeMessage(isDeleted: true)
            .canDelete(userId: 'student-a', ownerId: 'owner', isMember: true),
        isFalse,
      );
    });

    test('Pending message cannot be deleted', () {
      expect(
        makeMessage(pending: true)
            .canDelete(userId: 'student-a', ownerId: 'owner', isMember: true),
        isFalse,
      );
    });
  });

  group('Message ordering', () {
    test('Messages are sorted chronologically', () {
      final messages = [
        makeMessage(
          id: 'later',
          createdAt: baseTime.add(const Duration(minutes: 5)),
        ),
        makeMessage(id: 'earlier', createdAt: baseTime),
      ];

      messages.sort(GroupMessage.compare);

      expect(messages.first.id, 'earlier');
      expect(messages.last.id, 'later');
    });

    test('Equal timestamps use stable ID ordering', () {
      final messages = [
        makeMessage(id: 'b', createdAt: baseTime),
        makeMessage(id: 'a', createdAt: baseTime),
      ];

      messages.sort(GroupMessage.compare);

      expect(messages.first.id, 'a');
      expect(messages.last.id, 'b');
    });

    test('Pending messages use client time for ordering', () {
      final messages = [
        makeMessage(
          id: 'pending',
          pending: true,
          clientCreatedAt: baseTime.add(const Duration(minutes: 1)),
        ),
        makeMessage(id: 'confirmed', createdAt: baseTime),
      ];

      messages.sort(GroupMessage.compare);

      expect(messages.first.id, 'confirmed');
      expect(messages.last.id, 'pending');
    });
  });
}
