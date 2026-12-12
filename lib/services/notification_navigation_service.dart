import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_notification.dart';
import '../models/notification_destination.dart';

class NotificationNavigationException implements Exception {
  final String message;

  const NotificationNavigationException(this.message);

  @override
  String toString() => message;
}

class NotificationNavigationService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  NotificationNavigationService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  // Map notification types to supported application screens.
  static NotificationDestinationType destinationForType(
    AppNotificationType type,
  ) {
    switch (type) {
      case AppNotificationType.sessionInvitation:
      case AppNotificationType.sessionRevised:
      case AppNotificationType.sessionCancelled:
        return NotificationDestinationType.studySessions;

      case AppNotificationType.groupMessage:
        return NotificationDestinationType.groupChat;

      case AppNotificationType.resourceShared:
        return NotificationDestinationType.studyResources;

      case AppNotificationType.campusAnnouncement:
        return NotificationDestinationType.campusAnnouncement;

      case AppNotificationType.unknown:
        return NotificationDestinationType.notificationCenter;
    }
  }

  static bool isValidIdentifier(dynamic value) {
    return value is String && NotificationDestination.isValidIdentifier(value);
  }

  // Private push notifications must belong to the current user.
  static bool isValidPrivatePayload(
    Map<String, dynamic> payload,
    String userId,
  ) {
    return isValidIdentifier(userId) &&
        isValidIdentifier(payload['notificationId']) &&
        payload['recipientId'] == userId;
  }

  static bool hasGroupMembership(dynamic memberIds, String userId) {
    return userId.isNotEmpty && memberIds is List && memberIds.contains(userId);
  }

  void _verifyCurrentUser(String expectedUserId) {
    if (_auth.currentUser?.uid != expectedUserId) {
      throw const NotificationNavigationException(
        'Your account has changed. Please try again.',
      );
    }
  }

  // Resolve a notification received through Firebase Messaging.
  Future<NotificationDestination> resolvePayload(
    Map<String, dynamic> payload,
  ) async {
    if (payload['type'] == 'campus_announcement' &&
        !payload.containsKey('recipientId') &&
        !payload.containsKey('notificationId')) {
      return const NotificationDestination(
        type: NotificationDestinationType.campusAnnouncement,
      );
    }

    final user = _auth.currentUser;

    if (user == null) {
      throw const NotificationNavigationException(
        'Please sign in to view this notification.',
      );
    }

    if (!isValidPrivatePayload(payload, user.uid)) {
      throw const NotificationNavigationException(
        'This notification is not available for your account.',
      );
    }

    return resolveNotification(
      payload['notificationId'] as String,
      expectedRecipientId: user.uid,
    );
  }

  // Always retrieve the original notification from the server.
  Future<NotificationDestination> resolveNotification(
    String notificationId, {
    required String expectedRecipientId,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw const NotificationNavigationException(
        'Please sign in to view this notification.',
      );
    }

    if (user.uid != expectedRecipientId) {
      throw const NotificationNavigationException(
        'This notification belongs to another account.',
      );
    }

    if (!isValidIdentifier(notificationId)) {
      throw const NotificationNavigationException('Invalid notification.');
    }

    final userId = user.uid;

    final notificationRef = _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .doc(notificationId);

    final snapshot = await notificationRef.get(
      const GetOptions(source: Source.server),
    );

    _verifyCurrentUser(userId);

    if (!snapshot.exists || snapshot.data() == null) {
      throw const NotificationNavigationException(
        'This notification is no longer available.',
      );
    }

    final notification = AppNotification.fromMap(snapshot.id, snapshot.data()!);

    if (!notification.belongsTo(userId)) {
      throw const NotificationNavigationException(
        'You do not have access to this notification.',
      );
    }

    final destinationType = destinationForType(notification.type);

    final destination = NotificationDestination(
      type: destinationType,
      recipientId: userId,
      notificationId: notification.id,
      groupId: notification.groupId,
      targetId: notification.targetId,
    );

    if (!destination.requiresGroupMembership) {
      return destination;
    }

    if (!destination.hasValidGroupDestination) {
      throw const NotificationNavigationException(
        'The notification destination is invalid.',
      );
    }

    final groupRef = _firestore
        .collection('study_groups')
        .doc(destination.groupId);

    final groupSnapshot = await groupRef.get(
      const GetOptions(source: Source.server),
    );

    _verifyCurrentUser(userId);

    if (!groupSnapshot.exists) {
      throw const NotificationNavigationException(
        'This study group is no longer available.',
      );
    }

    final groupData = groupSnapshot.data();

    if (!hasGroupMembership(groupData?['memberIds'], userId)) {
      throw const NotificationNavigationException(
        'You are no longer a member of this study group.',
      );
    }

    // Confirm that the original destination still exists.
    final String collectionName;

    switch (destination.type) {
      case NotificationDestinationType.studySessions:
        collectionName = 'sessions';
        break;

      case NotificationDestinationType.groupChat:
        collectionName = 'messages';
        break;

      case NotificationDestinationType.studyResources:
        collectionName = 'resources';
        break;

      default:
        return destination;
    }

    final targetSnapshot = await groupRef
        .collection(collectionName)
        .doc(destination.targetId)
        .get(const GetOptions(source: Source.server));

    _verifyCurrentUser(userId);

    if (!targetSnapshot.exists) {
      throw const NotificationNavigationException(
        'The original study activity is no longer available.',
      );
    }

    if (destination.type == NotificationDestinationType.groupChat &&
        targetSnapshot.data()?['isDeleted'] == true) {
      throw const NotificationNavigationException(
        'This message has been deleted.',
      );
    }

    return destination;
  }

  static String errorMessage(Object error) {
    if (error is NotificationNavigationException) {
      return error.message;
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You no longer have access to this study activity.';

        case 'unavailable':
        case 'deadline-exceeded':
          return 'Connect to the internet and try again.';

        case 'not-found':
          return 'This study activity is no longer available.';
      }
    }

    return 'Unable to open this notification. Please try again.';
  }
}
