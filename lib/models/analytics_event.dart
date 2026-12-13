enum AnalyticsEvent {
  dashboardViewed('dashboard_viewed'),
  studyRoomsViewed('study_rooms_viewed'),
  studyGroupsViewed('study_groups_viewed'),
  studyGroupJoined('study_group_joined'),
  studySessionCreated('study_session_created'),
  focusTimerStarted('focus_timer_started'),
  resourceUploaded('resource_uploaded'),
  aiPlannerViewed('ai_planner_viewed'),
  studyPlanGenerated('study_plan_generated'),
  studyPlanSaved('study_plan_saved'),
  graduateOptimizerViewed('graduate_optimizer_viewed'),
  optimizedPlanGenerated('optimized_plan_generated'),
  researchResultsViewed('research_results_viewed'),
  notificationCenterViewed('notification_center_viewed');

  final String eventName;

  const AnalyticsEvent(this.eventName);
}

class AnalyticsParameters {
  // Only predefined, non-identifying parameters are allowed.
  static const allowedParameters = <String>{
    'strategy',
    'is_feasible',
    'assignment_count',
    'candidate_count',
    'planning_days',
    'duration_minutes',
    'timer_mode',
    'file_type',
  };

  static const allowedStrategies = <String>{
    'deadline_first',
    'intelligent',
    'optimized',
  };

  static const allowedTimerModes = <String>{'individual', 'shared'};

  static const allowedFileTypes = <String>{'pdf', 'png', 'jpg', 'jpeg', 'txt'};

  static Map<String, Object> sanitize(Map<String, Object?> parameters) {
    final sanitized = <String, Object>{};

    for (final entry in parameters.entries) {
      final key = entry.key;
      final value = entry.value;

      if (!allowedParameters.contains(key) || value == null) {
        continue;
      }

      switch (key) {
        case 'strategy':
          if (value is String && allowedStrategies.contains(value)) {
            sanitized[key] = value;
          }
          break;

        case 'timer_mode':
          if (value is String && allowedTimerModes.contains(value)) {
            sanitized[key] = value;
          }
          break;

        case 'file_type':
          if (value is String &&
              allowedFileTypes.contains(value.toLowerCase())) {
            sanitized[key] = value.toLowerCase();
          }
          break;

        case 'is_feasible':
          if (value is bool) {
            sanitized[key] = value ? 1 : 0;
          } else if (value is int && (value == 0 || value == 1)) {
            sanitized[key] = value;
          }
          break;

        case 'assignment_count':
          if (value is int && value >= 0 && value <= 10000) {
            sanitized[key] = value;
          }
          break;

        case 'candidate_count':
          if (value is int && value >= 2 && value <= 24) {
            sanitized[key] = value;
          }
          break;

        case 'planning_days':
          if (value is int && value >= 1 && value <= 30) {
            sanitized[key] = value;
          }
          break;

        case 'duration_minutes':
          if (value is int && value >= 1 && value <= 120) {
            sanitized[key] = value;
          }
          break;
      }
    }

    return sanitized;
  }
}
