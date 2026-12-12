enum NotificationDestinationType {
  studySessions,
  groupChat,
  studyResources,
  campusAnnouncement,
  notificationCenter,
}

class NotificationDestination {
  final NotificationDestinationType type;
  final String recipientId;
  final String notificationId;
  final String groupId;
  final String targetId;

  const NotificationDestination({
    required this.type,
    this.recipientId = '',
    this.notificationId = '',
    this.groupId = '',
    this.targetId = '',
  });

  // These destinations require authentication and group membership.
  bool get requiresGroupMembership {
    return type == NotificationDestinationType.studySessions ||
        type == NotificationDestinationType.groupChat ||
        type == NotificationDestinationType.studyResources;
  }

  bool get requiresAuthentication {
    return type != NotificationDestinationType.campusAnnouncement;
  }

  bool get hasValidGroupDestination {
    if (!requiresGroupMembership) {
      return false;
    }

    return isValidIdentifier(recipientId) &&
        isValidIdentifier(notificationId) &&
        isValidIdentifier(groupId) &&
        isValidIdentifier(targetId);
  }

  bool belongsTo(String userId) {
    return userId.isNotEmpty && recipientId == userId;
  }

  static bool isValidIdentifier(String value) {
    return value.isNotEmpty &&
        value.length <= 1024 &&
        value != '.' &&
        value != '..' &&
        !RegExp(r'\s|/').hasMatch(value);
  }
}
