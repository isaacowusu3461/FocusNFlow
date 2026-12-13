import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/saved_study_plan.dart';
import '../models/study_plan.dart';
import '../providers/planner_provider.dart';
import 'scheduling_evaluator.dart';

class StudyPlanException implements Exception {
  final String message;

  const StudyPlanException(this.message);

  @override
  String toString() => message;
}

class StudyPlanService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const int historyLimit = 50;

  StudyPlanService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  String _requireUser() {
    final user = _auth.currentUser;

    if (user == null) {
      throw const StudyPlanException(
        'Sign in to manage your saved study plans.',
      );
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> _collection(String userId) {
    return _firestore.collection('users').doc(userId).collection('study_plans');
  }

  static bool isValidDocumentId(String id) {
    return id.isNotEmpty &&
        id.trim() == id &&
        id.length <= 1024 &&
        id != '.' &&
        id != '..' &&
        !id.contains('/');
  }

  Stream<List<SavedStudyPlan>> watchSavedPlans() {
    final userId = _requireUser();

    return _collection(userId)
        .orderBy('createdAt', descending: true)
        .limit(historyLimit)
        .snapshots()
        .map((snapshot) {
          if (_auth.currentUser?.uid != userId) {
            return <SavedStudyPlan>[];
          }

          final plans = <SavedStudyPlan>[];

          for (final document in snapshot.docs) {
            plans.add(SavedStudyPlan.fromMap(document.id, document.data()));
          }

          return plans..sort(SavedStudyPlan.compare);
        });
  }

  Future<String> savePlan({
    required String expectedUserId,
    required PlannerResult result,
    required SchedulingStrategy strategy,
  }) async {
    final userId = _requireUser();

    if (userId != expectedUserId) {
      throw const StudyPlanException(
        'Your account has changed. Generate a new plan.',
      );
    }

    final plan = result.planFor(strategy);

    // Evaluate the plan again instead of relying only
    // on the previously displayed evaluation result.
    final metrics = const SchedulingEvaluator().evaluate(result.input, plan);

    if (!metrics.isFeasible) {
      throw const StudyPlanException(
        'A plan with constraint violations cannot be saved.',
      );
    }

    if (plan.totalAssignments == 0) {
      throw const StudyPlanException(
        'There are no assignments in this study plan.',
      );
    }

    if (!SavedStudyPlan.isValidPlan(plan)) {
      throw const StudyPlanException(
        'The study plan contains invalid data or exceeds '
        'the supported storage limits.',
      );
    }

    final document = _collection(userId).doc();

    final saved = SavedStudyPlan(id: document.id, plan: plan);

    if (_auth.currentUser?.uid != userId) {
      throw const StudyPlanException('Your account has changed.');
    }

    await document.set(saved.toMap());

    return document.id;
  }

  Future<SavedStudyPlan?> getPlan(String planId) async {
    final userId = _requireUser();

    if (!isValidDocumentId(planId)) {
      throw const StudyPlanException('Invalid study plan identifier.');
    }

    final document = await _collection(userId)
        .doc(planId)
        .get(const GetOptions(source: Source.server));

    if (_auth.currentUser?.uid != userId) {
      throw const StudyPlanException('Your account has changed.');
    }

    final data = document.data();

    if (!document.exists || data == null) {
      return null;
    }

    return SavedStudyPlan.fromMap(document.id, data);
  }

  Future<void> deletePlan(String planId) async {
    final userId = _requireUser();

    if (!isValidDocumentId(planId)) {
      throw const StudyPlanException('Invalid study plan identifier.');
    }

    await _collection(userId).doc(planId).delete();
  }

  static String errorMessage(Object error) {
    if (error is StudyPlanException) {
      return error.message;
    }

    if (error is FormatException) {
      return 'A saved study plan contains unsupported '
          'or invalid data.';
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to access '
              'this study plan.';

        case 'unauthenticated':
          return 'Please sign in again.';

        case 'unavailable':
          return 'The service is unavailable. '
              'Check your internet connection.';

        case 'resource-exhausted':
          return 'The storage service limit was reached.';

        case 'invalid-argument':
          return 'The study plan contains invalid data.';

        default:
          return 'Unable to complete the study plan operation.';
      }
    }

    return 'Something went wrong. Please try again.';
  }
}
