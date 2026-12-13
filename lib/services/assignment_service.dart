import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/study_assignment.dart';

class AssignmentException implements Exception {
  final String message;

  const AssignmentException(this.message);

  @override
  String toString() => message;
}

class AssignmentService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  AssignmentService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  String _requireUser() {
    final user = _auth.currentUser;

    if (user == null) {
      throw const AssignmentException('Please sign in to manage assignments.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> _assignments(String uid) {
    return _firestore.collection('users').doc(uid).collection('assignments');
  }

  void _verifyUser(String uid) {
    if (_auth.currentUser?.uid != uid) {
      throw const AssignmentException(
        'Your account has changed. Please try again.',
      );
    }
  }

  static String normalizeCourse(String value) {
    return value
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceFirstMapped(
          RegExp(r'^([A-Z]+)([0-9])'),
          (match) => '${match[1]} ${match[2]}',
        );
  }

  static String? validateAssignment(
    StudyAssignment assignment, {
    required DateTime now,
    bool requireFutureDeadline = true,
  }) {
    if (!StudyAssignment.isValidTitle(assignment.title)) {
      return 'Enter a title between 3 and 100 characters.';
    }

    if (!StudyAssignment.isValidDescription(assignment.description)) {
      return 'Description cannot exceed 1000 characters.';
    }

    if (!StudyAssignment.isValidCourseCode(
      normalizeCourse(assignment.courseCode),
    )) {
      return 'Select a valid course.';
    }

    if (!StudyAssignment.isValidDuration(assignment.estimatedMinutes)) {
      return 'Study duration must be between 15 and 2400 minutes.';
    }

    if (requireFutureDeadline &&
        !StudyAssignment.isValidDeadline(assignment.deadline, now)) {
      return 'Select a future deadline.';
    }

    if (!StudyAssignment.isValidPrerequisites(
      assignment.id,
      assignment.prerequisiteIds,
    )) {
      return 'Invalid prerequisite assignments.';
    }

    return null;
  }

  // Checks the assignment dependency graph before saving.
  static bool hasCircularDependency(List<StudyAssignment> assignments) {
    final graph = {
      for (final assignment in assignments)
        assignment.id: assignment.prerequisiteIds,
    };

    final visiting = <String>{};
    final visited = <String>{};

    bool visit(String id) {
      if (visiting.contains(id)) {
        return true;
      }

      if (visited.contains(id)) {
        return false;
      }

      visiting.add(id);

      for (final prerequisite in graph[id] ?? <String>[]) {
        if (graph.containsKey(prerequisite) && visit(prerequisite)) {
          return true;
        }
      }

      visiting.remove(id);
      visited.add(id);

      return false;
    }

    return graph.keys.any(visit);
  }

  static bool hasMissingPrerequisites(
    StudyAssignment assignment,
    List<StudyAssignment> assignments,
  ) {
    final ids = assignments.map((item) => item.id).toSet();

    return assignment.prerequisiteIds.any((id) => !ids.contains(id));
  }

  static bool hasDependentAssignments(
    String assignmentId,
    List<StudyAssignment> assignments,
  ) {
    return assignments.any(
      (item) =>
          item.id != assignmentId &&
          item.prerequisiteIds.contains(assignmentId),
    );
  }

  static List<StudyAssignment> filterAssignments(
    List<StudyAssignment> assignments, {
    String search = '',
    String? courseCode,
    AssignmentStatus? status,
    AssignmentDifficulty? difficulty,
    bool overdueOnly = false,
    DateTime? now,
  }) {
    final query = search.trim().toLowerCase();
    final currentTime = now ?? DateTime.now();

    final results = assignments.where((assignment) {
      final matchesSearch =
          query.isEmpty ||
          assignment.title.toLowerCase().contains(query) ||
          assignment.description.toLowerCase().contains(query) ||
          assignment.courseCode.toLowerCase().contains(query);

      final matchesCourse =
          courseCode == null ||
          normalizeCourse(assignment.courseCode) == normalizeCourse(courseCode);

      final matchesStatus = status == null || assignment.status == status;

      final matchesDifficulty =
          difficulty == null || assignment.difficulty == difficulty;

      final matchesOverdue =
          !overdueOnly || assignment.isOverdueAt(currentTime);

      return matchesSearch &&
          matchesCourse &&
          matchesStatus &&
          matchesDifficulty &&
          matchesOverdue;
    }).toList();

    results.sort(StudyAssignment.compareByDeadline);

    return results;
  }

  Stream<List<StudyAssignment>> watchAssignments() {
    final uid = _requireUser();

    return _assignments(uid)
        .orderBy('deadline')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => StudyAssignment.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<List<StudyAssignment>> getAssignments() async {
    final uid = _requireUser();

    final snapshot = await _assignments(uid)
        .get(const GetOptions(source: Source.server));

    _verifyUser(uid);

    return snapshot.docs
        .map((doc) => StudyAssignment.fromMap(doc.id, doc.data()))
        .toList();
  }

  Future<void> _validateCourse(String uid, String courseCode) async {
    final profile = await _firestore
        .collection('users')
        .doc(uid)
        .get(const GetOptions(source: Source.server));

    _verifyUser(uid);

    final courses = List<String>.from(profile.data()?['courses'] ?? [])
        .map(normalizeCourse)
        .toSet();

    if (!courses.contains(normalizeCourse(courseCode))) {
      throw const AssignmentException('Select a course from your profile.');
    }
  }

  Future<String> createAssignment(StudyAssignment assignment) async {
    final uid = _requireUser();
    final reference = _assignments(uid).doc();

    final item = StudyAssignment(
      id: reference.id,
      title: assignment.title.trim(),
      description: assignment.description.trim(),
      courseCode: normalizeCourse(assignment.courseCode),
      deadline: assignment.deadline,
      estimatedMinutes: assignment.estimatedMinutes,
      difficulty: assignment.difficulty,
      prerequisiteIds: List<String>.from(assignment.prerequisiteIds),
    );

    final error = validateAssignment(item, now: DateTime.now());

    if (error != null) {
      throw AssignmentException(error);
    }

    await _validateCourse(uid, item.courseCode);

    final existing = await getAssignments();

    _verifyUser(uid);

    if (hasMissingPrerequisites(item, existing)) {
      throw const AssignmentException(
        'One or more prerequisites no longer exist.',
      );
    }

    if (hasCircularDependency([...existing, item])) {
      throw const AssignmentException(
        'Circular assignment dependencies are not allowed.',
      );
    }

    await reference.set(item.toMap());

    return reference.id;
  }

  Future<void> updateAssignment(StudyAssignment assignment) async {
    final uid = _requireUser();

    final error = validateAssignment(
      assignment,
      now: DateTime.now(),
      requireFutureDeadline: false,
    );

    if (error != null) {
      throw AssignmentException(error);
    }

    await _validateCourse(uid, assignment.courseCode);

    final existing = await getAssignments();

    _verifyUser(uid);

    if (!existing.any((item) => item.id == assignment.id)) {
      throw const AssignmentException('This assignment no longer exists.');
    }

    if (hasMissingPrerequisites(assignment, existing)) {
      throw const AssignmentException(
        'One or more prerequisites no longer exist.',
      );
    }

    final updated = existing
        .map((item) => item.id == assignment.id ? assignment : item)
        .toList();

    if (hasCircularDependency(updated)) {
      throw const AssignmentException(
        'Circular assignment dependencies are not allowed.',
      );
    }

    await _assignments(uid).doc(assignment.id).update({
      'title': assignment.title.trim(),
      'description': assignment.description.trim(),
      'courseCode': normalizeCourse(assignment.courseCode),
      'deadline': Timestamp.fromDate(assignment.deadline),
      'estimatedMinutes': assignment.estimatedMinutes,
      'difficulty': assignment.difficulty.name,
      'prerequisiteIds': assignment.prerequisiteIds,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setCompleted(String assignmentId, bool completed) async {
    final uid = _requireUser();

    await _assignments(uid).doc(assignmentId).update({
      'status': completed
          ? AssignmentStatus.completed.name
          : AssignmentStatus.pending.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteAssignment(String assignmentId) async {
    final uid = _requireUser();
    final existing = await getAssignments();

    _verifyUser(uid);

    if (hasDependentAssignments(assignmentId, existing)) {
      throw const AssignmentException(
        'Remove this assignment from its dependent assignments '
        'before deleting it.',
      );
    }

    await _assignments(uid).doc(assignmentId).delete();
  }

  static String errorMessage(Object error) {
    if (error is AssignmentException) {
      return error.message;
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to perform this action.';
        case 'unavailable':
          return 'Network unavailable. Please try again.';
        case 'not-found':
          return 'This assignment no longer exists.';
      }
    }

    return 'Unable to complete the assignment operation.';
  }
}
