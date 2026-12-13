import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/saved_study_plan.dart';
import '../services/study_plan_service.dart';
import 'auth_provider.dart';

final studyPlanServiceProvider = Provider<StudyPlanService>((ref) {
  return StudyPlanService();
});

final savedStudyPlansProvider = StreamProvider.autoDispose
    .family<List<SavedStudyPlan>, String>((ref, userId) {
      final user = ref.watch(authStateProvider).asData?.value;

      if (user == null || user.uid != userId) {
        return Stream.value(<SavedStudyPlan>[]);
      }

      return ref.watch(studyPlanServiceProvider).watchSavedPlans();
    });
