import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_notification.dart';

class NotificationException implements Exception {
  final String message;

  const NotificationException(this.message);

  @override
  String toString() => message;
}

class NotificationService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const int notificationLimit = 100;
  static const int batchLimit = 400;

  NotificationService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  User _requireUser() {
    final user = _auth.currentUser;

    if (user == null) {
      throw const NotificationException('You must be signed in.');
    }

    return user;
  }

  CollectionReference<Map<String, dynamic>> _notifications(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications');
  }

  // Listen for notification changes in real time.
  Stream<List<AppNotification>> watchNotifications() {
    final user = _requireUser();

    return _notifications(user.uid)
        .orderBy('createdAt', descending: true)
        .limit(notificationLimit)
        .snapshots()
        .map((snapshot) {
          final notifications = snapshot.docs.map((document) {
            return AppNotification.fromMap(document.id, document.data());
          }).toList();

          notifications.sort(AppNotification.compare);

          return notifications;
        });
  }

  // Count unread notifications independently of the display limit.
  Stream<int> watchUnreadCount() {
    final user = _requireUser();

    return _notifications(user.uid)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Future<void> markAsRead(String notificationId) async {
    final user = _requireUser();

    if (notificationId.trim().isEmpty) {
      throw const NotificationException('Invalid notification.');
    }

    final reference = _notifications(user.uid).doc(notificationId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);

      if (!snapshot.exists) {
        throw const NotificationException('Notification not found.');
      }

      final data = snapshot.data()!;

      if (data['recipientId'] != user.uid) {
        throw const NotificationException(
          'You cannot access this notification.',
        );
      }

      if (data['isRead'] == true) {
        return;
      }

      transaction.update(reference, {
        'isRead': true,
        'readAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<int> markAllAsRead() async {
    final user = _requireUser();

    final snapshot = await _notifications(user.uid)
        .where('isRead', isEqualTo: false)
        .get(const GetOptions(source: Source.server));

    int updated = 0;

    // Use small transactions to avoid Firestore write limits
    // and handle notifications read by another device.
    for (int index = 0; index < snapshot.docs.length; index += batchLimit) {
      if (_auth.currentUser?.uid != user.uid) {
        throw const NotificationException(
          'Your authentication session has changed.',
        );
      }

      final documents = snapshot.docs.skip(index).take(batchLimit).toList();

      final count = await _firestore.runTransaction<int>((transaction) async {
        final currentDocuments = <DocumentSnapshot<Map<String, dynamic>>>[];

        for (final document in documents) {
          currentDocuments.add(await transaction.get(document.reference));
        }

        int changed = 0;

        for (final document in currentDocuments) {
          final data = document.data();

          if (data == null ||
              data['recipientId'] != user.uid ||
              data['isRead'] != false) {
            continue;
          }

          transaction.update(document.reference, {
            'isRead': true,
            'readAt': FieldValue.serverTimestamp(),
          });

          changed++;
        }

        return changed;
      });

      updated += count;
    }

    return updated;
  }

  static List<AppNotification> filterNotifications(
    List<AppNotification> notifications, {
    bool unreadOnly = false,
    AppNotificationType? type,
    String search = '',
  }) {
    final query = search.trim().toLowerCase();

    final results = notifications.where((notification) {
      if (unreadOnly && notification.isRead) {
        return false;
      }

      if (type != null && notification.type != type) {
        return false;
      }

      if (query.isNotEmpty) {
        final searchableText = [
          notification.title,
          notification.body,
          notification.groupName,
          notification.typeLabel,
        ].join(' ').toLowerCase();

        if (!searchableText.contains(query)) {
          return false;
        }
      }

      return true;
    }).toList();

    results.sort(AppNotification.compare);

    return results;
  }

  static String errorMessage(Object error) {
    if (error is NotificationException) {
      return error.message;
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to access '
              'these notifications.';
        case 'unavailable':
          return 'Network unavailable. Check your connection.';
        case 'not-found':
          return 'The notification could not be found.';
        case 'aborted':
          return 'The notification changed. Please try again.';
      }
    }

    return 'Unable to complete the notification operation.';
  }
}
