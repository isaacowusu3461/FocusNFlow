import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/study_assignment.dart';
import '../services/assignment_service.dart';
import 'auth_provider.dart';

final assignmentServiceProvider = Provider<AssignmentService>((ref) {
  return AssignmentService();
});

final assignmentsProvider = StreamProvider.autoDispose<List<StudyAssignment>>((
  ref,
) {
  final user = ref.watch(authStateProvider).asData?.value;

  if (user == null) {
    return Stream.value(<StudyAssignment>[]);
  }

  return ref.watch(assignmentServiceProvider).watchAssignments();
});

final pendingAssignmentsProvider = Provider.autoDispose<List<StudyAssignment>>((
  ref,
) {
  final assignments =
      ref.watch(assignmentsProvider).asData?.value ?? <StudyAssignment>[];

  return assignments.where((assignment) => !assignment.isCompleted).toList();
});
