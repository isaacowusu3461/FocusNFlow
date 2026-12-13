import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_user.dart';
import '../models/scheduling_input.dart';
import '../models/study_assignment.dart';
import '../models/study_plan.dart';
import '../models/study_session.dart';
import '../services/scheduling_engine.dart';
import '../services/scheduling_evaluator.dart';
import '../services/scheduling_input_builder.dart';

class PlannerSettings {
  final int planningDays;
  final int maxStudyMinutesPerDay;
  final int preferredBlockMinutes;
  final int breakMinutes;

  const PlannerSettings({
    this.planningDays = 7,
    this.maxStudyMinutesPerDay = 240,
    this.preferredBlockMinutes = 60,
    this.breakMinutes = 10,
  });

  bool get isValid =>
      planningDays >= 1 &&
      planningDays <= 30 &&
      maxStudyMinutesPerDay >= 15 &&
      maxStudyMinutesPerDay <= 720 &&
      preferredBlockMinutes >= 15 &&
      preferredBlockMinutes <= 180 &&
      preferredBlockMinutes <= maxStudyMinutesPerDay &&
      breakMinutes >= 0 &&
      breakMinutes <= 60;

  PlannerSettings copyWith({
    int? planningDays,
    int? maxStudyMinutesPerDay,
    int? preferredBlockMinutes,
    int? breakMinutes,
  }) {
    return PlannerSettings(
      planningDays: planningDays ?? this.planningDays,
      maxStudyMinutesPerDay:
          maxStudyMinutesPerDay ?? this.maxStudyMinutesPerDay,
      preferredBlockMinutes:
          preferredBlockMinutes ?? this.preferredBlockMinutes,
      breakMinutes: breakMinutes ?? this.breakMinutes,
    );
  }
}

class PlannerResult {
  final SchedulingInput input;
  final StudyPlan intelligentPlan;
  final StudyPlan baselinePlan;
  final SchedulingMetrics intelligentMetrics;
  final SchedulingMetrics baselineMetrics;

  const PlannerResult({
    required this.input,
    required this.intelligentPlan,
    required this.baselinePlan,
    required this.intelligentMetrics,
    required this.baselineMetrics,
  });

  StudyPlan planFor(SchedulingStrategy strategy) {
    return strategy == SchedulingStrategy.intelligent
        ? intelligentPlan
        : baselinePlan;
  }

  SchedulingMetrics metricsFor(SchedulingStrategy strategy) {
    return strategy == SchedulingStrategy.intelligent
        ? intelligentMetrics
        : baselineMetrics;
  }

  double get workloadImprovement =>
      intelligentMetrics.workloadPercentage -
      baselineMetrics.workloadPercentage;

  double get completionImprovement =>
      intelligentMetrics.completionPercentage -
      baselineMetrics.completionPercentage;

  bool get bothFeasible =>
      intelligentMetrics.isFeasible && baselineMetrics.isFeasible;
}

class PlannerState {
  final PlannerSettings settings;
  final PlannerResult? result;
  final SchedulingStrategy selectedStrategy;
  final bool isGenerating;
  final String? error;

  const PlannerState({
    this.settings = const PlannerSettings(),
    this.result,
    this.selectedStrategy = SchedulingStrategy.intelligent,
    this.isGenerating = false,
    this.error,
  });

  StudyPlan? get selectedPlan => result?.planFor(selectedStrategy);

  SchedulingMetrics? get selectedMetrics =>
      result?.metricsFor(selectedStrategy);

  bool get hasResult => result != null;
}

final schedulingEngineProvider = Provider<SchedulingEngine>((ref) {
  return const SchedulingEngine();
});

final schedulingEvaluatorProvider = Provider<SchedulingEvaluator>((ref) {
  return const SchedulingEvaluator();
});

final schedulingInputBuilderProvider = Provider<SchedulingInputBuilder>((ref) {
  return const SchedulingInputBuilder();
});

// Keep the generated plan associated with the current account.
final plannerProvider = NotifierProvider.autoDispose
    .family<PlannerController, PlannerState, String>(PlannerController.new);

class PlannerController extends Notifier<PlannerState> {
  final String userId;

  PlannerController(this.userId);

  @override
  PlannerState build() {
    return const PlannerState();
  }

  void updateSettings(PlannerSettings settings) {
    if (state.isGenerating) return;

    // Previous results are no longer valid after settings change.
    state = PlannerState(
      settings: settings,
      selectedStrategy: state.selectedStrategy,
    );
  }

  void selectStrategy(SchedulingStrategy strategy) {
    if (state.isGenerating) return;

    state = PlannerState(
      settings: state.settings,
      result: state.result,
      selectedStrategy: strategy,
      error: state.error,
    );
  }

  void clearResult() {
    state = PlannerState(
      settings: state.settings,
      selectedStrategy: state.selectedStrategy,
    );
  }

  void reset() {
    state = const PlannerState();
  }

  void generate({
    required AppUser user,
    required List<StudyAssignment> assignments,
    required List<StudySession> sessions,
    required DateTime now,
  }) {
    if (state.isGenerating) return;

    final settings = state.settings;
    final strategy = state.selectedStrategy;

    if (user.uid != userId) {
      state = PlannerState(
        settings: settings,
        error: 'Your account has changed. Please try again.',
      );
      return;
    }

    if (!settings.isValid) {
      state = PlannerState(
        settings: settings,
        error: 'Please review your planning preferences.',
      );
      return;
    }

    state = PlannerState(
      settings: settings,
      selectedStrategy: strategy,
      isGenerating: true,
    );

    try {
      final input = ref
          .read(schedulingInputBuilderProvider)
          .build(
            user: user,
            assignments: assignments,
            sessions: sessions,
            now: now,
            planningDays: settings.planningDays,
            maxStudyMinutesPerDay: settings.maxStudyMinutesPerDay,
            preferredBlockMinutes: settings.preferredBlockMinutes,
            breakMinutes: settings.breakMinutes,
          );

      final engine = ref.read(schedulingEngineProvider);
      final evaluator = ref.read(schedulingEvaluatorProvider);

      final intelligent = engine.generate(
        input,
        strategy: SchedulingStrategy.intelligent,
      );

      final baseline = engine.generate(
        input,
        strategy: SchedulingStrategy.deadlineFirst,
      );

      final intelligentMetrics = evaluator.evaluate(input, intelligent);

      final baselineMetrics = evaluator.evaluate(input, baseline);

      state = PlannerState(
        settings: settings,
        selectedStrategy: strategy,
        result: PlannerResult(
          input: input,
          intelligentPlan: intelligent,
          baselinePlan: baseline,
          intelligentMetrics: intelligentMetrics,
          baselineMetrics: baselineMetrics,
        ),
      );
    } catch (_) {
      state = PlannerState(
        settings: settings,
        selectedStrategy: strategy,
        error:
            'Unable to generate a study plan. '
            'Review your assignments and availability.',
      );
    }
  }
}
