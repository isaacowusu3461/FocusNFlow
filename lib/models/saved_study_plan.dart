import 'package:cloud_firestore/cloud_firestore.dart';

import 'study_plan.dart';

class SavedStudyPlan {
  static const int schemaVersion = 1;
  static const int maxBlocks = 500;
  static const int maxUnscheduledAssignments = 200;

  final String id;
  final StudyPlan plan;
  final DateTime? createdAt;

  const SavedStudyPlan({required this.id, required this.plan, this.createdAt});

  static Map<String, dynamic> blockToMap(StudyBlock block) {
    return {
      'assignmentId': block.assignmentId,
      'title': block.title,
      'courseCode': block.courseCode,
      'start': Timestamp.fromDate(block.start),
      'end': Timestamp.fromDate(block.end),
      'type': block.type.name,
      'explanation': block.explanation,
    };
  }

  static StudyBlock blockFromMap(Map<String, dynamic> data) {
    return StudyBlock(
      assignmentId: data['assignmentId'] as String,
      title: data['title'] as String,
      courseCode: data['courseCode'] as String,
      start: (data['start'] as Timestamp).toDate(),
      end: (data['end'] as Timestamp).toDate(),
      type: StudyBlockType.values.byName(data['type'] as String),
      explanation: data['explanation'] as String,
    );
  }

  static Map<String, dynamic> unscheduledToMap(
    UnscheduledAssignment assignment,
  ) {
    return {
      'assignmentId': assignment.assignmentId,
      'title': assignment.title,
      'remainingMinutes': assignment.remainingMinutes,
      'reason': assignment.reason.name,
      'explanation': assignment.explanation,
    };
  }

  static UnscheduledAssignment unscheduledFromMap(Map<String, dynamic> data) {
    return UnscheduledAssignment(
      assignmentId: data['assignmentId'] as String,
      title: data['title'] as String,
      remainingMinutes: data['remainingMinutes'] as int,
      reason: UnscheduledReason.values.byName(data['reason'] as String),
      explanation: data['explanation'] as String,
    );
  }

  factory SavedStudyPlan.fromMap(String id, Map<String, dynamic> data) {
    if (data['schemaVersion'] != schemaVersion) {
      throw const FormatException('Unsupported study plan schema.');
    }

    final blocks = (data['blocks'] as List)
        .map((block) => blockFromMap(Map<String, dynamic>.from(block as Map)))
        .toList();

    final unscheduled = (data['unscheduledAssignments'] as List)
        .map(
          (assignment) =>
              unscheduledFromMap(Map<String, dynamic>.from(assignment as Map)),
        )
        .toList();

    final plan = StudyPlan(
      id: id,
      strategy: SchedulingStrategy.values.byName(data['strategy'] as String),
      generatedAt: (data['generatedAt'] as Timestamp).toDate(),
      planningStart: (data['planningStart'] as Timestamp).toDate(),
      planningEnd: (data['planningEnd'] as Timestamp).toDate(),
      blocks: blocks,
      unscheduledAssignments: unscheduled,
      totalRequiredMinutes: data['totalRequiredMinutes'] as int,
      totalAssignments: data['totalAssignments'] as int,
      fullyScheduledAssignments: data['fullyScheduledAssignments'] as int,
    );

    if (!isValidPlan(plan)) {
      throw const FormatException('Invalid saved study plan.');
    }

    return SavedStudyPlan(
      id: id,
      plan: plan,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    if (!isValidPlan(plan)) {
      throw const FormatException('The study plan cannot be saved.');
    }

    return {
      'schemaVersion': schemaVersion,
      'strategy': plan.strategy.name,
      'generatedAt': Timestamp.fromDate(plan.generatedAt),
      'planningStart': Timestamp.fromDate(plan.planningStart),
      'planningEnd': Timestamp.fromDate(plan.planningEnd),
      'blocks': plan.blocks.map(blockToMap).toList(),
      'unscheduledAssignments': plan.unscheduledAssignments
          .map(unscheduledToMap)
          .toList(),
      'totalRequiredMinutes': plan.totalRequiredMinutes,
      'totalAssignments': plan.totalAssignments,
      'fullyScheduledAssignments': plan.fullyScheduledAssignments,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
    };
  }

  static bool isValidPlan(StudyPlan plan) {
    if (!plan.planningEnd.isAfter(plan.planningStart)) {
      return false;
    }

    if (plan.planningEnd.difference(plan.planningStart).inSeconds >
        const Duration(days: 30).inSeconds) {
      return false;
    }

    if (plan.blocks.length > maxBlocks ||
        plan.unscheduledAssignments.length > maxUnscheduledAssignments) {
      return false;
    }

    if (plan.totalAssignments < 0 ||
        plan.totalAssignments > 200 ||
        plan.totalRequiredMinutes < 0 ||
        plan.totalRequiredMinutes > 480000 ||
        plan.fullyScheduledAssignments < 0 ||
        plan.fullyScheduledAssignments > plan.totalAssignments) {
      return false;
    }

    if (plan.hasOverlappingBlocks) {
      return false;
    }

    final remainingIds = <String>{};

    for (final block in plan.blocks) {
      if (block.start.isBefore(plan.planningStart) ||
          block.end.isAfter(plan.planningEnd) ||
          block.durationMinutes <= 0 ||
          block.durationMinutes > 180 ||
          block.title.trim().isEmpty ||
          block.title.length > 100 ||
          block.courseCode.length > 30 ||
          block.assignmentId.length > 1024 ||
          block.explanation.length > 500) {
        return false;
      }

      if (block.isStudyBlock && block.assignmentId.trim().isEmpty) {
        return false;
      }
    }

    for (final assignment in plan.unscheduledAssignments) {
      if (assignment.assignmentId.trim().isEmpty ||
          assignment.assignmentId.length > 1024 ||
          !remainingIds.add(assignment.assignmentId) ||
          assignment.title.trim().isEmpty ||
          assignment.title.length > 100 ||
          assignment.remainingMinutes <= 0 ||
          assignment.remainingMinutes > 2400 ||
          assignment.explanation.length > 500) {
        return false;
      }
    }

    if (plan.fullyScheduledAssignments + plan.unscheduledAssignments.length !=
        plan.totalAssignments) {
      return false;
    }

    return plan.scheduledStudyMinutes + plan.unscheduledMinutes ==
        plan.totalRequiredMinutes;
  }

  bool isExpiredAt(DateTime now) {
    return !plan.planningEnd.isAfter(now);
  }

  static int compare(SavedStudyPlan first, SavedStudyPlan second) {
    final firstDate = first.createdAt ?? first.plan.generatedAt;

    final secondDate = second.createdAt ?? second.plan.generatedAt;

    return secondDate.compareTo(firstDate);
  }
}
