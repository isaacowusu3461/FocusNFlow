import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/analytics_event.dart';
import 'package:focusnflow/services/analytics_service.dart';

void main() {
  late AnalyticsService service;
  late List<String> recordedEvents;
  late List<Map<String, Object>> recordedParameters;

  setUp(() {
    recordedEvents = [];
    recordedParameters = [];

    service = AnalyticsService(
      logger: (name, parameters) async {
        recordedEvents.add(name);
        recordedParameters.add(Map<String, Object>.from(parameters));
      },
    );
  });

  group('Analytics event definitions', () {
    test('T1: all 14 custom events are defined', () {
      expect(AnalyticsEvent.values.length, 14);
    });

    test('T2: event names are unique', () {
      final names = AnalyticsEvent.values
          .map((event) => event.eventName)
          .toSet();

      expect(names.length, 14);
    });

    test('T3: event names follow Firebase naming rules', () {
      final pattern = RegExp(r'^[a-z][a-z0-9_]{0,39}$');

      for (final event in AnalyticsEvent.values) {
        expect(pattern.hasMatch(event.eventName), isTrue);
      }
    });

    test('T4: reserved event prefixes are avoided', () {
      for (final event in AnalyticsEvent.values) {
        expect(event.eventName.startsWith('firebase_'), isFalse);

        expect(event.eventName.startsWith('google_'), isFalse);

        expect(event.eventName.startsWith('ga_'), isFalse);
      }
    });
  });

  group('Analytics privacy and validation', () {
    test('T5: empty parameters are accepted', () {
      expect(AnalyticsParameters.sanitize({}), isEmpty);
    });

    test('T6: student email is removed', () {
      expect(
        AnalyticsParameters.sanitize({'email': 'student@example.com'}),
        isEmpty,
      );
    });

    test('T7: student name is removed', () {
      expect(
        AnalyticsParameters.sanitize({'display_name': 'Example Student'}),
        isEmpty,
      );
    });

    test('T8: user identifiers are removed', () {
      expect(
        AnalyticsParameters.sanitize({
          'uid': 'example-user',
          'user_id': 'example-user',
        }),
        isEmpty,
      );
    });

    test('T9: assignment titles are removed', () {
      expect(
        AnalyticsParameters.sanitize({
          'assignment_title': 'Private assignment',
        }),
        isEmpty,
      );
    });

    test('T10: message content is removed', () {
      expect(
        AnalyticsParameters.sanitize({'message': 'Private message'}),
        isEmpty,
      );
    });

    test('T11: resource filenames are removed', () {
      expect(
        AnalyticsParameters.sanitize({'file_name': 'private_document.pdf'}),
        isEmpty,
      );
    });

    test('T12: valid scheduling strategy is retained', () {
      expect(AnalyticsParameters.sanitize({'strategy': 'intelligent'}), {
        'strategy': 'intelligent',
      });
    });

    test('T13: invalid strategy is removed', () {
      expect(AnalyticsParameters.sanitize({'strategy': 'unknown'}), isEmpty);
    });

    test('T14: true feasibility is converted to integer', () {
      expect(AnalyticsParameters.sanitize({'is_feasible': true}), {
        'is_feasible': 1,
      });
    });

    test('T15: false feasibility is converted to integer', () {
      expect(AnalyticsParameters.sanitize({'is_feasible': false}), {
        'is_feasible': 0,
      });
    });

    test('T16: invalid feasibility value is removed', () {
      expect(AnalyticsParameters.sanitize({'is_feasible': 5}), isEmpty);
    });

    test('T17: valid candidate count is retained', () {
      expect(AnalyticsParameters.sanitize({'candidate_count': 12}), {
        'candidate_count': 12,
      });
    });

    test('T18: excessive candidate count is removed', () {
      expect(AnalyticsParameters.sanitize({'candidate_count': 100}), isEmpty);
    });

    test('T19: invalid low candidate count is removed', () {
      expect(AnalyticsParameters.sanitize({'candidate_count': 1}), isEmpty);
    });

    test('T20: valid planning horizon is retained', () {
      expect(AnalyticsParameters.sanitize({'planning_days': 7}), {
        'planning_days': 7,
      });
    });

    test('T21: invalid planning horizon is removed', () {
      expect(AnalyticsParameters.sanitize({'planning_days': 31}), isEmpty);
    });

    test('T22: negative assignment count is removed', () {
      expect(AnalyticsParameters.sanitize({'assignment_count': -1}), isEmpty);
    });

    test('T23: zero assignments is valid', () {
      expect(AnalyticsParameters.sanitize({'assignment_count': 0}), {
        'assignment_count': 0,
      });
    });

    test('T24: valid timer duration is retained', () {
      expect(AnalyticsParameters.sanitize({'duration_minutes': 25}), {
        'duration_minutes': 25,
      });
    });

    test('T25: invalid timer duration is removed', () {
      expect(AnalyticsParameters.sanitize({'duration_minutes': 0}), isEmpty);
    });

    test('T26: valid timer mode is retained', () {
      expect(AnalyticsParameters.sanitize({'timer_mode': 'shared'}), {
        'timer_mode': 'shared',
      });
    });

    test('T27: invalid timer mode is removed', () {
      expect(AnalyticsParameters.sanitize({'timer_mode': 'unknown'}), isEmpty);
    });

    test('T28: supported file type is normalized', () {
      expect(AnalyticsParameters.sanitize({'file_type': 'PDF'}), {
        'file_type': 'pdf',
      });
    });

    test('T29: unsupported file type is removed', () {
      expect(AnalyticsParameters.sanitize({'file_type': 'exe'}), isEmpty);
    });

    test('T30: null parameter values are removed', () {
      expect(AnalyticsParameters.sanitize({'strategy': null}), isEmpty);
    });

    test('T31: valid parameters survive privacy filtering', () {
      expect(
        AnalyticsParameters.sanitize({
          'email': 'student@example.com',
          'strategy': 'optimized',
          'candidate_count': 8,
          'is_feasible': true,
        }),
        {'strategy': 'optimized', 'candidate_count': 8, 'is_feasible': 1},
      );
    });
  });

  group('Analytics service', () {
    test('T32: dashboard event is recorded', () async {
      await service.dashboardViewed();

      expect(recordedEvents, ['dashboard_viewed']);
    });

    test('T33: rooms event is recorded', () async {
      await service.studyRoomsViewed();

      expect(recordedEvents, ['study_rooms_viewed']);
    });

    test('T34: groups event is recorded', () async {
      await service.studyGroupsViewed();

      expect(recordedEvents, ['study_groups_viewed']);
    });

    test('T35: group membership event is recorded', () async {
      await service.studyGroupJoined();

      expect(recordedEvents, ['study_group_joined']);
    });

    test('T36: session creation event is recorded', () async {
      await service.studySessionCreated();

      expect(recordedEvents, ['study_session_created']);
    });

    test('T37: timer event contains safe parameters', () async {
      await service.focusTimerStarted(
        durationMinutes: 25,
        timerMode: 'individual',
      );

      expect(recordedEvents, ['focus_timer_started']);

      expect(recordedParameters.single, {
        'duration_minutes': 25,
        'timer_mode': 'individual',
      });
    });

    test('T38: resource upload event is recorded', () async {
      await service.resourceUploaded(fileType: 'pdf');

      expect(recordedEvents, ['resource_uploaded']);

      expect(recordedParameters.single, {'file_type': 'pdf'});
    });

    test('T39: AI planner view is recorded', () async {
      await service.aiPlannerViewed();

      expect(recordedEvents, ['ai_planner_viewed']);
    });

    test('T40: generated plan event is recorded', () async {
      await service.studyPlanGenerated(
        assignmentCount: 3,
        planningDays: 7,
        isFeasible: true,
      );

      expect(recordedEvents, ['study_plan_generated']);

      expect(recordedParameters.single, {
        'strategy': 'intelligent',
        'assignment_count': 3,
        'planning_days': 7,
        'is_feasible': 1,
      });
    });

    test('T41: saved plan event is recorded', () async {
      await service.studyPlanSaved(strategy: 'deadline_first');

      expect(recordedEvents, ['study_plan_saved']);

      expect(recordedParameters.single, {'strategy': 'deadline_first'});
    });

    test('T42: graduate optimizer view is recorded', () async {
      await service.graduateOptimizerViewed();

      expect(recordedEvents, ['graduate_optimizer_viewed']);
    });

    test('T43: optimized plan event is recorded', () async {
      await service.optimizedPlanGenerated(
        candidateCount: 12,
        assignmentCount: 4,
        planningDays: 7,
        isFeasible: true,
      );

      expect(recordedEvents, ['optimized_plan_generated']);

      expect(recordedParameters.single, {
        'strategy': 'optimized',
        'candidate_count': 12,
        'assignment_count': 4,
        'planning_days': 7,
        'is_feasible': 1,
      });
    });

    test('T44: research results view is recorded', () async {
      await service.researchResultsViewed();

      expect(recordedEvents, ['research_results_viewed']);
    });

    test('T45: notification center view is recorded', () async {
      await service.notificationCenterViewed();

      expect(recordedEvents, ['notification_center_viewed']);
    });

    test('T46: logging failures do not propagate', () async {
      final failingService = AnalyticsService(
        logger: (name, parameters) async {
          throw StateError('Analytics unavailable');
        },
      );

      await expectLater(failingService.dashboardViewed(), completes);
    });

    test('T47: raw events are privacy filtered', () async {
      await service.logEvent(
        AnalyticsEvent.studyPlanGenerated,
        parameters: {'email': 'student@example.com', 'assignment_count': 3},
      );

      expect(recordedParameters.single, {'assignment_count': 3});
    });

    test('T48: funnel events preserve interaction order', () async {
      await service.dashboardViewed();
      await service.aiPlannerViewed();

      await service.studyPlanGenerated(
        assignmentCount: 3,
        planningDays: 7,
        isFeasible: true,
      );

      await service.studyPlanSaved(strategy: 'intelligent');

      expect(recordedEvents, [
        'dashboard_viewed',
        'ai_planner_viewed',
        'study_plan_generated',
        'study_plan_saved',
      ]);
    });
  });
}
