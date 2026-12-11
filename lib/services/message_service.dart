import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/group_message.dart';
import '../models/study_group.dart';

class MessageException implements Exception {
  final String message;

  const MessageException(this.message);

  @override
  String toString() => message;
}

class MessageService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const int maxMessageLength = 1000;

  MessageService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> _messages(String groupId) {
    return _firestore
        .collection('study_groups')
        .doc(groupId)
        .collection('messages');
  }

  User _requireUser() {
    final user = _auth.currentUser;

    if (user == null) {
      throw const MessageException('You must be signed in.');
    }

    return user;
  }

  static String? validateMessage(String? value) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Enter a message first.';
    }

    if (text.length > maxMessageLength) {
      return 'Messages cannot exceed 1000 characters.';
    }

    return null;
  }

  Stream<List<GroupMessage>> watchMessages(String groupId) {
    _requireUser();

    return _messages(groupId)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
          final messages = snapshot.docs.map((document) {
            return GroupMessage.fromMap(
              document.id,
              document.data(),
              hasPendingWrites: document.metadata.hasPendingWrites,
            );
          }).toList();

          messages.sort(GroupMessage.compare);

          return messages;
        });
  }

  Future<void> sendMessage({
    required StudyGroup group,
    required String text,
  }) async {
    final user = _requireUser();

    if (!group.isMember(user.uid)) {
      throw const MessageException('Only group members can send messages.');
    }

    final validationError = validateMessage(text);

    if (validationError != null) {
      throw MessageException(validationError);
    }

    final senderName = group.memberNames[user.uid];

    if (senderName == null || senderName.isEmpty) {
      throw const MessageException(
        'Your group membership could not be verified.',
      );
    }

    final reference = _messages(group.id).doc();

    // Firestore queues this write if the device is offline.
    await reference.set({
      'senderId': user.uid,
      'senderName': senderName,
      'text': text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'clientCreatedAt': Timestamp.now(),
      'isDeleted': false,
      'deletedAt': null,
      'deletedBy': null,
    });
  }

  Future<void> deleteMessage({
    required String groupId,
    required String messageId,
  }) async {
    final user = _requireUser();

    final groupReference = _firestore.collection('study_groups').doc(groupId);

    final messageReference = _messages(groupId).doc(messageId);

    await _firestore.runTransaction((transaction) async {
      final groupSnapshot = await transaction.get(groupReference);

      final messageSnapshot = await transaction.get(messageReference);

      if (!groupSnapshot.exists || !messageSnapshot.exists) {
        throw const MessageException('This message is no longer available.');
      }

      final group = StudyGroup.fromMap(groupSnapshot.id, groupSnapshot.data()!);

      final message = GroupMessage.fromMap(
        messageSnapshot.id,
        messageSnapshot.data()!,
      );

      if (!message.canDelete(
        userId: user.uid,
        ownerId: group.ownerId,
        isMember: group.isMember(user.uid),
      )) {
        throw const MessageException('You cannot delete this message.');
      }

      // Remove the original content but preserve its position.
      transaction.update(messageReference, {
        'text': '',
        'isDeleted': true,
        'deletedAt': FieldValue.serverTimestamp(),
        'deletedBy': user.uid,
      });
    });
  }

  static String errorMessage(Object error) {
    if (error is MessageException) {
      return error.message;
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You no longer have permission '
              'to perform this action.';

        case 'unavailable':
          return 'Network unavailable. '
              'Please check your connection.';

        case 'not-found':
          return 'This message is no longer available.';

        case 'aborted':
          return 'The message changed during your request. '
              'Please try again.';
      }
    }

    return 'Unable to complete the messaging request.';
  }
}
