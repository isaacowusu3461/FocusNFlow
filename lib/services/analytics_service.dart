import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

import '../models/analytics_event.dart';

typedef AnalyticsEventLogger = Future<void> Function(
  String name,
  Map<String, Object> parameters,
);

class AnalyticsService {
  final AnalyticsEventLogger _logger;

  // The injected logger allows analytics to be tested
  // without connecting to Firebase.
  AnalyticsService({required AnalyticsEventLogger logger}) : this._(logger);

  AnalyticsService._(this._logger);

  factory AnalyticsService.firebase() {
    return AnalyticsService(
      logger: (name, parameters) async {
        await FirebaseAnalytics.instance.logEvent(
          name: name,
          parameters: parameters.isEmpty ? null : parameters,
        );
      },
    );
  }

  Future<void> logEvent(
    AnalyticsEvent event, {
    Map<String, Object?> parameters = const {},
  }) async {
    final sanitized = AnalyticsParameters.sanitize(parameters);

    try {
      await _logger(event.eventName, sanitized);
    } catch (_) {
      // Analytics must not interrupt application features.
      // Do not print event parameters or private information.
      debugPrint('Analytics event could not be recorded.');
    }
  }

  Future<void> dashboardViewed() {
    return logEvent(AnalyticsEvent.dashboardViewed);
  }

  Future<void> studyRoomsViewed() {
    return logEvent(AnalyticsEvent.studyRoomsViewed);
  }

  Future<void> studyGroupsViewed() {
    return logEvent(AnalyticsEvent.studyGroupsViewed);
  }

  Future<void> studyGroupJoined() {
    return logEvent(AnalyticsEvent.studyGroupJoined);
  }

  Future<void> studySessionCreated() {
    return logEvent(AnalyticsEvent.studySessionCreated);
  }

  Future<void> focusTimerStarted({
    required int durationMinutes,
    required String timerMode,
  }) {
    return logEvent(
      AnalyticsEvent.focusTimerStarted,
      parameters: {
        'duration_minutes': durationMinutes,
        'timer_mode': timerMode,
      },
    );
  }

  Future<void> resourceUploaded({required String fileType}) {
    return logEvent(
      AnalyticsEvent.resourceUploaded,
      parameters: {'file_type': fileType},
    );
  }

  Future<void> aiPlannerViewed() {
    return logEvent(AnalyticsEvent.aiPlannerViewed);
  }

  Future<void> studyPlanGenerated({
    required int assignmentCount,
    required int planningDays,
    required bool isFeasible,
  }) {
    return logEvent(
      AnalyticsEvent.studyPlanGenerated,
      parameters: {
        'strategy': 'intelligent',
        'assignment_count': assignmentCount,
        'planning_days': planningDays,
        'is_feasible': isFeasible,
      },
    );
  }

  Future<void> studyPlanSaved({required String strategy}) {
    return logEvent(
      AnalyticsEvent.studyPlanSaved,
      parameters: {'strategy': strategy},
    );
  }

  Future<void> graduateOptimizerViewed() {
    return logEvent(AnalyticsEvent.graduateOptimizerViewed);
  }

  Future<void> optimizedPlanGenerated({
    required int candidateCount,
    required int assignmentCount,
    required int planningDays,
    required bool isFeasible,
  }) {
    return logEvent(
      AnalyticsEvent.optimizedPlanGenerated,
      parameters: {
        'strategy': 'optimized',
        'candidate_count': candidateCount,
        'assignment_count': assignmentCount,
        'planning_days': planningDays,
        'is_feasible': isFeasible,
      },
    );
  }

  Future<void> researchResultsViewed() {
    return logEvent(AnalyticsEvent.researchResultsViewed);
  }

  Future<void> notificationCenterViewed() {
    return logEvent(AnalyticsEvent.notificationCenterViewed);
  }
}
