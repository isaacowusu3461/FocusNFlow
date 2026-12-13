import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_user.dart';
import '../models/optimization_result.dart';
import '../models/study_assignment.dart';
import '../models/study_session.dart';
import '../services/graduate_optimization_engine.dart';
import '../services/scheduling_input_builder.dart';

enum OptimizationView { baseline, intelligent, optimized }

class GraduateOptimizationSettings {
  final int planningDays;
  final int dailyLimit;
  final int blockMinutes;
  final int breakMinutes;

  const GraduateOptimizationSettings({
    this.planningDays = 7,
    this.dailyLimit = 240,
    this.blockMinutes = 60,
    this.breakMinutes = 10,
  });

  bool get isValid =>
      planningDays >= 1 &&
      planningDays <= 30 &&
      dailyLimit >= 15 &&
      dailyLimit <= 720 &&
      blockMinutes >= 15 &&
      blockMinutes <= 180 &&
      blockMinutes <= dailyLimit &&
      breakMinutes >= 0 &&
      breakMinutes <= 60;

  GraduateOptimizationSettings copyWith({
    int? planningDays,
    int? dailyLimit,
    int? blockMinutes,
    int? breakMinutes,
  }) {
    return GraduateOptimizationSettings(
      planningDays: planningDays ?? this.planningDays,
      dailyLimit: dailyLimit ?? this.dailyLimit,
      blockMinutes: blockMinutes ?? this.blockMinutes,
      breakMinutes: breakMinutes ?? this.breakMinutes,
    );
  }
}

class GraduateOptimizationState {
  final GraduateOptimizationSettings settings;
  final OptimizationResult? result;
  final OptimizationView selectedView;
  final bool isGenerating;
  final String? error;

  const GraduateOptimizationState({
    this.settings = const GraduateOptimizationSettings(),
    this.result,
    this.selectedView = OptimizationView.optimized,
    this.isGenerating = false,
    this.error,
  });

  bool get hasResult => result != null;

  OptimizationCandidate? get selectedCandidate {
    final current = result;

    if (current == null) return null;

    return switch (selectedView) {
      OptimizationView.baseline => current.baseline,
      OptimizationView.intelligent => current.intelligent,
      OptimizationView.optimized => current.selected,
    };
  }
}

final graduateOptimizationEngineProvider = Provider<GraduateOptimizationEngine>(
  (ref) {
    return const GraduateOptimizationEngine();
  },
);

final graduateOptimizationProvider = NotifierProvider.autoDispose
    .family<GraduateOptimizationController, GraduateOptimizationState, String>(
      GraduateOptimizationController.new,
    );

class GraduateOptimizationController
    extends Notifier<GraduateOptimizationState> {
  final String userId;

  GraduateOptimizationController(this.userId);

  @override
  GraduateOptimizationState build() {
    return const GraduateOptimizationState();
  }

  void updateSettings(GraduateOptimizationSettings settings) {
    if (state.isGenerating) return;

    // A changed configuration invalidates the old result.
    state = GraduateOptimizationState(
      settings: settings,
      selectedView: state.selectedView,
    );
  }

  void selectView(OptimizationView view) {
    if (state.isGenerating) return;

    state = GraduateOptimizationState(
      settings: state.settings,
      result: state.result,
      selectedView: view,
      error: state.error,
    );
  }

  void clearResult() {
    if (state.isGenerating) return;

    state = GraduateOptimizationState(
      settings: state.settings,
      selectedView: state.selectedView,
    );
  }

  void reset() {
    if (state.isGenerating) return;

    state = const GraduateOptimizationState();
  }

  void generate({
    required AppUser user,
    required List<StudyAssignment> assignments,
    required List<StudySession> sessions,
    required DateTime now,
    int candidateLimit =
        GraduateOptimizationEngine.maximumCandidates,
  }) {
    if (state.isGenerating) return;

    final settings = state.settings;

    if (user.uid != userId) {
      state = GraduateOptimizationState(
        settings: settings,
        error: 'Your account session has changed.',
      );

      return;
    }

    if (!settings.isValid) {
      state = GraduateOptimizationState(
        settings: settings,
        error: 'Please select valid scheduling preferences.',
      );

      return;
    }

    state = GraduateOptimizationState(settings: settings, isGenerating: true);

    try {
      const builder = SchedulingInputBuilder();

      final input = builder.build(
        user: user,
        assignments: assignments,
        sessions: sessions,
        now: now,
        planningDays: settings.planningDays,
        maxStudyMinutesPerDay: settings.dailyLimit,
        preferredBlockMinutes: settings.blockMinutes,
        minimumBlockMinutes: 15,
        breakMinutes: settings.breakMinutes,
      );

      final engine = ref.read(graduateOptimizationEngineProvider);

      final result = engine.optimize(
        input,
        candidateLimit: candidateLimit,
      );

      state = GraduateOptimizationState(
        settings: settings,
        result: result,
        selectedView: OptimizationView.optimized,
      );
    } on OptimizationException catch (error) {
      state = GraduateOptimizationState(
        settings: settings,
        error: error.message,
      );
    } catch (_) {
      state = GraduateOptimizationState(
        settings: settings,
        error:
            'Unable to generate an optimized study plan. '
            'Please review your assignments and availability.',
      );
    }
  }
}
