
import 'package:cloud_firestore/cloud_firestore.dart';

enum AssignmentDifficulty {
  easy,
  medium,
  hard,
}

enum AssignmentStatus {
  pending,
  completed,
}

class StudyAssignment {
  final String id;
  final String title;
  final String description;
  final String courseCode;
  final DateTime deadline;
  final int estimatedMinutes;
  final AssignmentDifficulty difficulty;
  final AssignmentStatus status;
  final List<String> prerequisiteIds;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static const int minEstimatedMinutes = 15;
  static const int maxEstimatedMinutes = 2400;
  static const int maxPrerequisites = 10;

  const StudyAssignment({
    required this.id,
    required this.title,
    required this.courseCode,
    required this.deadline,
    required this.estimatedMinutes,
    this.description = '',
    this.difficulty = AssignmentDifficulty.medium,
    this.status = AssignmentStatus.pending,
    this.prerequisiteIds = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory StudyAssignment.fromMap(
    String id,
    Map<String, dynamic> data,
  ) {
    return StudyAssignment(
      id: id,
      title: data['title'] as String,
      description: data['description'] as String? ?? '',
      courseCode: data['courseCode'] as String,
      deadline: (data['deadline'] as Timestamp).toDate(),
      estimatedMinutes: data['estimatedMinutes'] as int,
      difficulty: AssignmentDifficulty.values.byName(
        data['difficulty'] as String,
      ),
      status: AssignmentStatus.values.byName(
        data['status'] as String,
      ),
      prerequisiteIds: List<String>.from(
        data['prerequisiteIds'] as List? ?? [],
      ),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'courseCode': courseCode,
      'deadline': Timestamp.fromDate(deadline),
      'estimatedMinutes': estimatedMinutes,
      'difficulty': difficulty.name,
      'status': status.name,
      'prerequisiteIds': prerequisiteIds,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  bool get isCompleted =>
      status == AssignmentStatus.completed;

  bool isOverdueAt(DateTime now) {
    return !isCompleted && deadline.isBefore(now);
  }

  bool isDueWithin(
    DateTime now,
    Duration duration,
  ) {
    if (isCompleted || duration.isNegative) {
      return false;
    }

    return !deadline.isBefore(now) &&
        !deadline.isAfter(now.add(duration));
  }

  int get difficultyWeight {
    switch (difficulty) {
      case AssignmentDifficulty.easy:
        return 1;
      case AssignmentDifficulty.medium:
        return 2;
      case AssignmentDifficulty.hard:
        return 3;
    }
  }

  String get difficultyLabel {
    switch (difficulty) {
      case AssignmentDifficulty.easy:
        return 'Easy';
      case AssignmentDifficulty.medium:
        return 'Medium';
      case AssignmentDifficulty.hard:
        return 'Hard';
    }
  }

  String get statusLabel {
    return isCompleted ? 'Completed' : 'Pending';
  }

  String get formattedDuration {
    final hours = estimatedMinutes ~/ 60;
    final minutes = estimatedMinutes % 60;

    if (hours == 0) {
      return '$minutes min';
    }

    if (minutes == 0) {
      return '${hours}h';
    }

    return '${hours}h ${minutes}m';
  }

  static bool isValidTitle(String value) {
    final title = value.trim();

    return title.length >= 3 && title.length <= 100;
  }

  static bool isValidDescription(String value) {
    return value.trim().length <= 1000;
  }

  static bool isValidCourseCode(String value) {
    return RegExp(
      r'^[A-Z]{2,8} [0-9]{3,5}[A-Z]?$',
    ).hasMatch(value.trim());
  }

  static bool isValidDuration(int minutes) {
    return minutes >= minEstimatedMinutes &&
        minutes <= maxEstimatedMinutes;
  }

  static bool isValidDeadline(
    DateTime deadline,
    DateTime now,
  ) {
    return deadline.isAfter(now);
  }

  static bool isValidPrerequisites(
    String assignmentId,
    List<String> ids,
  ) {
    if (ids.length > maxPrerequisites) {
      return false;
    }

    if (ids.toSet().length != ids.length) {
      return false;
    }

    return ids.every(
      (id) =>
          id.isNotEmpty &&
          id == id.trim() &&
          id != assignmentId &&
          id != '.' &&
          id != '..' &&
          !id.contains('/') &&
          id.length <= 1024,
    );
  }

  static int compareByDeadline(
    StudyAssignment first,
    StudyAssignment second,
  ) {
    final result = first.deadline.compareTo(
      second.deadline,
    );

    if (result != 0) {
      return result;
    }

    return first.id.compareTo(second.id);
  }

  StudyAssignment copyWith({
    String? title,
    String? description,
    String? courseCode,
    DateTime? deadline,
    int? estimatedMinutes,
    AssignmentDifficulty? difficulty,
    AssignmentStatus? status,
    List<String>? prerequisiteIds,
  }) {
    return StudyAssignment(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      courseCode: courseCode ?? this.courseCode,
      deadline: deadline ?? this.deadline,
      estimatedMinutes:
          estimatedMinutes ?? this.estimatedMinutes,
      difficulty: difficulty ?? this.difficulty,
      status: status ?? this.status,
      prerequisiteIds:
          prerequisiteIds ?? this.prerequisiteIds,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
