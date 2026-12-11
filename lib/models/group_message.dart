import 'package:cloud_firestore/cloud_firestore.dart';

class GroupMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime? createdAt;
  final DateTime clientCreatedAt;
  final bool isDeleted;
  final DateTime? deletedAt;
  final String? deletedBy;
  final bool hasPendingWrites;

  const GroupMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.clientCreatedAt,
    this.createdAt,
    this.isDeleted = false,
    this.deletedAt,
    this.deletedBy,
    this.hasPendingWrites = false,
  });

  factory GroupMessage.fromMap(
    String id,
    Map<String, dynamic> data, {
    bool hasPendingWrites = false,
  }) {
    return GroupMessage(
      id: id,
      senderId: data['senderId'] as String? ?? '',
      senderName: data['senderName'] as String? ?? 'Student',
      text: data['text'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      clientCreatedAt:
          (data['clientCreatedAt'] as Timestamp?)?.toDate() ??
          DateTime.fromMillisecondsSinceEpoch(0),
      isDeleted: data['isDeleted'] as bool? ?? false,
      deletedAt: (data['deletedAt'] as Timestamp?)?.toDate(),
      deletedBy: data['deletedBy'] as String?,
      hasPendingWrites: hasPendingWrites,
    );
  }

  // Use the client timestamp while the server write is pending.
  DateTime get displayTime => createdAt ?? clientCreatedAt;

  String get displayText {
    return isDeleted ? 'This message was deleted.' : text;
  }

  bool isMine(String userId) {
    return senderId == userId;
  }

  bool canDelete({
    required String userId,
    required String ownerId,
    required bool isMember,
  }) {
    return isMember &&
        !isDeleted &&
        !hasPendingWrites &&
        (senderId == userId || ownerId == userId);
  }

  static int compare(GroupMessage first, GroupMessage second) {
    final result = first.displayTime.compareTo(second.displayTime);

    if (result != 0) return result;

    // Keep ordering consistent when timestamps are identical.
    return first.id.compareTo(second.id);
  }
}
