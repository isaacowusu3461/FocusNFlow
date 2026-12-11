import 'package:cloud_firestore/cloud_firestore.dart';

class StudySession {
  final String id;
  final String groupId;
  final String title;
  final String description;
  final String location;
  final String organizerId;
  final String organizerName;
  final DateTime startAt;
  final DateTime endAt;
  final Map<String, String> responses;
  final String status;
  final int revision;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const StudySession({
    required this.id,
    required this.groupId,
    required this.title,
    required this.description,
    required this.location,
    required this.organizerId,
    required this.organizerName,
    required this.startAt,
    required this.endAt,
    required this.responses,
    this.status = 'active',
    this.revision = 1,
    this.createdAt,
    this.updatedAt,
  });

  factory StudySession.fromMap(String id, Map<String, dynamic> data) {
    return StudySession(
      id: id,
      groupId: data['groupId'] as String,
      title: data['title'] as String,
      description: data['description'] as String? ?? '',
      location: data['location'] as String,
      organizerId: data['organizerId'] as String,
      organizerName: data['organizerName'] as String,
      startAt: (data['startAt'] as Timestamp).toDate(),
      endAt: (data['endAt'] as Timestamp).toDate(),
      responses: Map<String, String>.from(data['responses'] as Map? ?? {}),
      status: data['status'] as String? ?? 'active',
      revision: data['revision'] as int? ?? 1,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  bool get isCancelled => status == 'cancelled';

  bool get hasEnded => !endAt.isAfter(DateTime.now());

  Duration get duration => endAt.difference(startAt);

  String responseFor(String userId) {
    return responses[userId] ?? 'pending';
  }

  bool isOrganizer(String userId) {
    return organizerId == userId;
  }

  int get acceptedCount {
    return responses.values.where((response) => response == 'accepted').length;
  }

  int get declinedCount {
    return responses.values.where((response) => response == 'declined').length;
  }

  int get pendingCount {
    return responses.values.where((response) => response == 'pending').length;
  }

  // Back-to-back sessions are allowed.
  static bool overlaps({
    required DateTime firstStart,
    required DateTime firstEnd,
    required DateTime secondStart,
    required DateTime secondEnd,
  }) {
    return firstStart.isBefore(secondEnd) && firstEnd.isAfter(secondStart);
  }

  bool conflictsWith(StudySession other) {
    if (isCancelled || other.isCancelled) {
      return false;
    }

    if (id == other.id && groupId == other.groupId) {
      return false;
    }

    return overlaps(
      firstStart: startAt,
      firstEnd: endAt,
      secondStart: other.startAt,
      secondEnd: other.endAt,
    );
  }

  static int compare(StudySession first, StudySession second) {
    final result = first.startAt.compareTo(second.startAt);

    if (result != 0) return result;

    final groupResult = first.groupId.compareTo(second.groupId);

    if (groupResult != 0) return groupResult;

    return first.id.compareTo(second.id);
  }
}
