import '../models/scheduling_input.dart';
import '../models/study_assignment.dart';

import 'evaluation_scenario.dart';

class EvaluationDataset {
  static const String version = '1.0.0';

  // Fixed local dates are used to make the experiments
  // independent of the current date.
  static final DateTime planningStart = DateTime(2027, 1, 11, 8);

  static final DateTime planningEnd = DateTime(2027, 1, 18);

  static DateTime time(int day, [int hour = 8, int minute = 0]) {
    return DateTime(2027, 1, 11 + day, hour, minute);
  }

  static StudyAssignment assignment(
    String id, {
    required int minutes,
    int deadlineDay = 6,
    int deadlineHour = 23,
    String courseCode = 'CSC 6370',
    AssignmentDifficulty difficulty = AssignmentDifficulty.medium,
    AssignmentStatus status = AssignmentStatus.pending,
    List<String> prerequisites = const [],
  }) {
    return StudyAssignment(
      id: id,
      title: 'Assignment $id',
      courseCode: courseCode,
      deadline: time(deadlineDay, deadlineHour),
      estimatedMinutes: minutes,
      difficulty: difficulty,
      status: status,
      prerequisiteIds: prerequisites,
    );
  }

  static StudyTimeWindow window(
    int day, {
    int startHour = 8,
    int startMinute = 0,
    int minutes = 240,
  }) {
    final start = time(day, startHour, startMinute);

    return StudyTimeWindow(
      start: start,
      end: start.add(Duration(minutes: minutes)),
    );
  }

  static List<StudyTimeWindow> standardAvailability() {
    return List.generate(5, (day) => window(day));
  }

  static EvaluationScenario scenario({
    required String id,
    required String name,
    required String description,
    required String category,
    required List<StudyAssignment> assignments,
    List<StudyTimeWindow>? availability,
    List<StudyTimeWindow> occupied = const [],
    int dailyLimit = 240,
    int blockMinutes = 60,
    int minimumBlockMinutes = 15,
    int breakMinutes = 10,
  }) {
    return EvaluationScenario(
      id: id,
      name: name,
      description: description,
      category: category,
      input: SchedulingInput(
        assignments: assignments,
        availableWindows: availability ?? standardAvailability(),
        occupiedWindows: occupied,
        planningStart: planningStart,
        planningEnd: planningEnd,
        maxStudyMinutesPerDay: dailyLimit,
        preferredBlockMinutes: blockMinutes,
        minimumBlockMinutes: minimumBlockMinutes,
        breakMinutes: breakMinutes,
      ),
    );
  }

  static List<EvaluationScenario> build() {
    return [
      scenario(
        id: 'E01',
        name: 'Single assignment',
        description: 'One assignment with sufficient availability.',
        category: 'Basic',
        assignments: [assignment('A1', minutes: 120)],
      ),

      scenario(
        id: 'E02',
        name: 'Multiple deadlines',
        description: 'Assignments with competing submission dates.',
        category: 'Deadline',
        assignments: [
          assignment('A1', minutes: 90, deadlineDay: 0, deadlineHour: 14),
          assignment('A2', minutes: 180, deadlineDay: 2),
          assignment('A3', minutes: 120, deadlineDay: 4),
        ],
      ),

      scenario(
        id: 'E03',
        name: 'Mixed difficulty',
        description: 'Easy, medium and hard assignments.',
        category: 'Difficulty',
        assignments: [
          assignment('A1', minutes: 60, difficulty: AssignmentDifficulty.easy),
          assignment(
            'A2',
            minutes: 180,
            difficulty: AssignmentDifficulty.medium,
          ),
          assignment('A3', minutes: 240, difficulty: AssignmentDifficulty.hard),
        ],
      ),

      scenario(
        id: 'E04',
        name: 'Heavy workload',
        description: 'Required workload exceeds available capacity.',
        category: 'Capacity',
        assignments: [
          assignment('A1', minutes: 480),
          assignment('A2', minutes: 420),
          assignment('A3', minutes: 360),
          assignment('A4', minutes: 300),
          assignment('A5', minutes: 240),
        ],
      ),

      scenario(
        id: 'E05',
        name: 'Light workload',
        description: 'Small workload distributed across five days.',
        category: 'Balance',
        assignments: [
          assignment('A1', minutes: 60),
          assignment('A2', minutes: 60),
          assignment('A3', minutes: 60),
        ],
      ),

      scenario(
        id: 'E06',
        name: 'Insufficient availability',
        description: 'Only one short study window is available.',
        category: 'Capacity',
        assignments: [assignment('A1', minutes: 240)],
        availability: [window(0, minutes: 60)],
      ),

      scenario(
        id: 'E07',
        name: 'Occupied study time',
        description: 'Existing commitments occupy study windows.',
        category: 'Conflict',
        assignments: [
          assignment('A1', minutes: 180),
          assignment('A2', minutes: 180),
        ],
        occupied: [
          window(0, startHour: 9, minutes: 90),
          window(1, startHour: 8, minutes: 120),
          window(2, startHour: 10, minutes: 60),
        ],
      ),

      scenario(
        id: 'E08',
        name: 'Prerequisite chain',
        description: 'Three assignments must follow dependency order.',
        category: 'Dependency',
        assignments: [
          assignment('A1', minutes: 90),
          assignment('A2', minutes: 120, prerequisites: ['A1']),
          assignment('A3', minutes: 180, prerequisites: ['A2']),
        ],
      ),

      scenario(
        id: 'E09',
        name: 'Multiple prerequisites',
        description: 'One assignment depends on two other assignments.',
        category: 'Dependency',
        assignments: [
          assignment('A1', minutes: 120),
          assignment('A2', minutes: 90),
          assignment('A3', minutes: 180, prerequisites: ['A1', 'A2']),
        ],
      ),

      scenario(
        id: 'E10',
        name: 'Missing prerequisite',
        description: 'An assignment references an unavailable dependency.',
        category: 'Invalid input',
        assignments: [
          assignment('A1', minutes: 120, prerequisites: ['MISSING']),
          assignment('A2', minutes: 60),
        ],
      ),

      scenario(
        id: 'E11',
        name: 'Circular dependency',
        description: 'Two assignments contain a dependency cycle.',
        category: 'Invalid input',
        assignments: [
          assignment('A1', minutes: 120, prerequisites: ['A2']),
          assignment('A2', minutes: 120, prerequisites: ['A1']),
          assignment('A3', minutes: 60),
        ],
      ),

      scenario(
        id: 'E12',
        name: 'Overdue assignment',
        description: 'One assignment has already passed its deadline.',
        category: 'Deadline',
        assignments: [
          assignment('A1', minutes: 120, deadlineDay: -1),
          assignment('A2', minutes: 90),
        ],
      ),

      scenario(
        id: 'E13',
        name: 'Completed assignments',
        description: 'Completed workload is excluded from scheduling.',
        category: 'Basic',
        assignments: [
          assignment('A1', minutes: 240, status: AssignmentStatus.completed),
          assignment('A2', minutes: 120, prerequisites: ['A1']),
        ],
      ),

      scenario(
        id: 'E14',
        name: 'Empty workload',
        description: 'No pending academic assignments.',
        category: 'Edge case',
        assignments: [],
      ),

      scenario(
        id: 'E15',
        name: 'Empty availability',
        description: 'Assignments exist but no study time is available.',
        category: 'Edge case',
        assignments: [assignment('A1', minutes: 180)],
        availability: [],
      ),

      scenario(
        id: 'E16',
        name: 'Strict daily limit',
        description: 'Study time is limited to one hour per day.',
        category: 'Capacity',
        assignments: [
          assignment('A1', minutes: 180),
          assignment('A2', minutes: 120),
          assignment('A3', minutes: 90),
        ],
        dailyLimit: 60,
        blockMinutes: 30,
      ),

      scenario(
        id: 'E17',
        name: 'Fragmented availability',
        description: 'Study availability consists of short separate windows.',
        category: 'Availability',
        assignments: [
          assignment('A1', minutes: 120),
          assignment('A2', minutes: 90),
        ],
        availability: [
          window(0, minutes: 30),
          window(0, startHour: 10, minutes: 45),
          window(1, minutes: 20),
          window(1, startHour: 14, minutes: 60),
          window(2, minutes: 45),
          window(3, startHour: 11, minutes: 60),
        ],
      ),

      scenario(
        id: 'E18',
        name: 'Extended recovery breaks',
        description: 'Study blocks require longer recovery periods.',
        category: 'Recovery',
        assignments: [
          assignment('A1', minutes: 240, difficulty: AssignmentDifficulty.hard),
          assignment('A2', minutes: 180),
        ],
        blockMinutes: 45,
        breakMinutes: 30,
      ),

      scenario(
        id: 'E19',
        name: 'Unequal daily availability',
        description: 'Available study duration varies across days.',
        category: 'Balance',
        assignments: [
          assignment('A1', minutes: 180),
          assignment('A2', minutes: 120),
          assignment('A3', minutes: 180, difficulty: AssignmentDifficulty.hard),
        ],
        availability: [
          window(0, minutes: 60),
          window(1, minutes: 180),
          window(2, minutes: 90),
          window(3, minutes: 240),
          window(4, minutes: 120),
        ],
      ),

      scenario(
        id: 'E20',
        name: 'Complex academic week',
        description: 'Multiple courses, deadlines, dependencies and conflicts.',
        category: 'Combined',
        assignments: [
          assignment(
            'A1',
            minutes: 90,
            deadlineDay: 0,
            deadlineHour: 15,
            courseCode: 'CSC 6370',
          ),
          assignment(
            'A2',
            minutes: 180,
            deadlineDay: 2,
            courseCode: 'CSC 6360',
            difficulty: AssignmentDifficulty.hard,
          ),
          assignment(
            'A3',
            minutes: 120,
            deadlineDay: 3,
            courseCode: 'CSC 6360',
            prerequisites: ['A2'],
          ),
          assignment(
            'A4',
            minutes: 240,
            deadlineDay: 5,
            courseCode: 'CSC 8210',
            difficulty: AssignmentDifficulty.hard,
          ),
          assignment(
            'A5',
            minutes: 60,
            deadlineDay: 4,
            courseCode: 'CSC 6370',
            difficulty: AssignmentDifficulty.easy,
          ),
          assignment(
            'A6',
            minutes: 180,
            courseCode: 'CSC 8210',
            prerequisites: ['A4'],
          ),
        ],
        availability: [
          window(0, minutes: 180),
          window(1, minutes: 240),
          window(2, minutes: 180),
          window(3, minutes: 240),
          window(4, minutes: 180),
          window(5, minutes: 120),
        ],
        occupied: [
          window(1, startHour: 9, minutes: 60),
          window(3, startHour: 10, minutes: 60),
        ],
        dailyLimit: 180,
        blockMinutes: 45,
        breakMinutes: 15,
      ),
    ];
  }

  static Map<String, dynamic> toJson() {
    return {
      'datasetVersion': version,
      'dataSource': 'Synthetic academic scheduling scenarios',
      'planningStart': planningStart.toIso8601String(),
      'planningEnd': planningEnd.toIso8601String(),
      'scenarios': build().map((scenario) => scenario.toJson()).toList(),
    };
  }
}
