import '../models/scheduling_input.dart';

class EvaluationScenario {
  final String id;
  final String name;
  final String description;
  final String category;
  final SchedulingInput input;

  const EvaluationScenario({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.input,
  });

  int get assignmentCount => input.assignments.length;

  int get pendingAssignmentCount => input.pendingAssignments.length;

  int get requiredMinutes => input.totalRequiredMinutes;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category,
      'assignmentCount': assignmentCount,
      'pendingAssignmentCount': pendingAssignmentCount,
      'requiredMinutes': requiredMinutes,
      'planningStart': input.planningStart.toIso8601String(),
      'planningEnd': input.planningEnd.toIso8601String(),
      'maxStudyMinutesPerDay': input.maxStudyMinutesPerDay,
      'preferredBlockMinutes': input.preferredBlockMinutes,
      'minimumBlockMinutes': input.minimumBlockMinutes,
      'breakMinutes': input.breakMinutes,
      'assignments': input.assignments.map((assignment) {
        return {
          'id': assignment.id,
          'title': assignment.title,
          'courseCode': assignment.courseCode,
          'deadline': assignment.deadline.toIso8601String(),
          'estimatedMinutes': assignment.estimatedMinutes,
          'difficulty': assignment.difficulty.name,
          'status': assignment.status.name,
          'prerequisiteIds': assignment.prerequisiteIds,
        };
      }).toList(),
      'availableWindows': input.availableWindows.map((window) {
        return {
          'start': window.start.toIso8601String(),
          'end': window.end.toIso8601String(),
        };
      }).toList(),
      'occupiedWindows': input.occupiedWindows.map((window) {
        return {
          'start': window.start.toIso8601String(),
          'end': window.end.toIso8601String(),
        };
      }).toList(),
    };
  }
}
