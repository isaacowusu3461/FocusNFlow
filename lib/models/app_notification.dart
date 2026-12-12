import 'package:cloud_firestore/cloud_firestore.dart';

enum AppNotificationType {
  sessionInvitation,
  sessionRevised,
  sessionCancelled,
  groupMessage,
  resourceShared,
  campusAnnouncement,
  unknown,
}

class AppNotification {
  final String id;
  final String recipientId;
  final String groupId;
  final String groupName;
  final AppNotificationType type;
  final String title;
  final String body;
  final String targetId;
  final String actorId;
  final String eventId;
  final bool isRead;
  final DateTime? readAt;
  final DateTime? createdAt;

  const AppNotification({
    required this.id,
    required this.recipientId,
    required this.groupId,
    required this.groupName,
    required this.type,
    required this.title,
    required this.body,
    required this.targetId,
    required this.actorId,
    required this.eventId,
    this.isRead = false,
    this.readAt,
    this.createdAt,
  });

  factory AppNotification.fromMap(String id, Map<String, dynamic> data) {
    return AppNotification(
      id: id,
      recipientId: data['recipientId'] as String? ?? '',
      groupId: data['groupId'] as String? ?? '',
      groupName: data['groupName'] as String? ?? '',
      type: parseType(data['type'] as String? ?? ''),
      title: data['title'] as String? ?? 'Notification',
      body: data['body'] as String? ?? '',
      targetId: data['targetId'] as String? ?? '',
      actorId: data['actorId'] as String? ?? '',
      eventId: data['eventId'] as String? ?? '',
      isRead: data['isRead'] as bool? ?? false,
      readAt: (data['readAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  static AppNotificationType parseType(String value) {
    switch (value) {
      case 'session_invitation':
        return AppNotificationType.sessionInvitation;
      case 'session_revised':
        return AppNotificationType.sessionRevised;
      case 'session_cancelled':
        return AppNotificationType.sessionCancelled;
      case 'group_message':
        return AppNotificationType.groupMessage;
      case 'resource_shared':
        return AppNotificationType.resourceShared;
      case 'campus_announcement':
        return AppNotificationType.campusAnnouncement;
      default:
        return AppNotificationType.unknown;
    }
  }

  String get typeLabel {
    switch (type) {
      case AppNotificationType.sessionInvitation:
        return 'Session Invitation';
      case AppNotificationType.sessionRevised:
        return 'Session Revised';
      case AppNotificationType.sessionCancelled:
        return 'Session Cancelled';
      case AppNotificationType.groupMessage:
        return 'Group Message';
      case AppNotificationType.resourceShared:
        return 'Shared Resource';
      case AppNotificationType.campusAnnouncement:
        return 'Campus Announcement';
      case AppNotificationType.unknown:
        return 'Notification';
    }
  }

  bool get isSessionNotification {
    return type == AppNotificationType.sessionInvitation ||
        type == AppNotificationType.sessionRevised ||
        type == AppNotificationType.sessionCancelled;
  }

  bool get isGroupNotification {
    return isSessionNotification ||
        type == AppNotificationType.groupMessage ||
        type == AppNotificationType.resourceShared;
  }

  bool get canNavigate {
    return isGroupNotification && groupId.isNotEmpty && targetId.isNotEmpty;
  }

  bool get isUnread => !isRead;

  bool belongsTo(String userId) {
    return userId.isNotEmpty && recipientId == userId;
  }

  // Display the newest notifications first.
  static int compare(AppNotification first, AppNotification second) {
    final firstDate = first.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);

    final secondDate =
        second.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);

    final result = secondDate.compareTo(firstDate);

    if (result != 0) {
      return result;
    }

    return first.id.compareTo(second.id);
  }
}
