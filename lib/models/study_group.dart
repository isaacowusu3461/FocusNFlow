
import 'package:cloud_firestore/cloud_firestore.dart';

class StudyGroup {
  final String id;
  final String name;
  final String description;
  final String courseCode;
  final String ownerId;
  final String ownerName;
  final int maxMembers;
  final List<String> memberIds;
  final Map<String, String> memberNames;
  final int memberCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const StudyGroup({
    required this.id,
    required this.name,
    required this.description,
    required this.courseCode,
    required this.ownerId,
    required this.ownerName,
    required this.maxMembers,
    required this.memberIds,
    required this.memberNames,
    required this.memberCount,
    this.createdAt,
    this.updatedAt,
  });

  factory StudyGroup.fromMap(
    String id,
    Map<String, dynamic> data,
  ) {
    return StudyGroup(
      id: id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      courseCode: data['courseCode'] as String? ?? '',
      ownerId: data['ownerId'] as String? ?? '',
      ownerName: data['ownerName'] as String? ?? '',
      maxMembers: (data['maxMembers'] as num?)?.toInt() ?? 2,
      memberIds: List<String>.from(
        data['memberIds'] ?? [],
      ),
      memberNames: Map<String, String>.from(
        data['memberNames'] ?? {},
      ),
      memberCount:
          (data['memberCount'] as num?)?.toInt() ?? 0,
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt:
          (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  bool isMember(String userId) {
    return memberIds.contains(userId);
  }

  bool isOwner(String userId) {
    return ownerId == userId;
  }

  bool get isFull {
    return memberCount >= maxMembers;
  }

  int get availableSlots {
    final slots = maxMembers - memberCount;

    return slots < 0 ? 0 : slots;
  }

  double get membershipRatio {
    if (maxMembers <= 0) return 0;

    return (memberCount / maxMembers)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  bool canJoin(String userId) {
    return userId.isNotEmpty &&
        !isMember(userId) &&
        !isFull;
  }

  bool canLeave(String userId) {
    return isMember(userId) && !isOwner(userId);
  }

  bool canRemoveMember(
    String requesterId,
    String targetId,
  ) {
    return isOwner(requesterId) &&
        targetId != ownerId &&
        isMember(targetId);
  }
}
