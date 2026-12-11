import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/study_session.dart';
import '../services/session_service.dart';
import 'auth_provider.dart';
import 'group_provider.dart';

final sessionServiceProvider = Provider<SessionService>((ref) {
  return SessionService();
});

final groupSessionsProvider = StreamProvider.autoDispose
    .family<List<StudySession>, String>((ref, groupId) {
      final user = ref.watch(authStateProvider).asData?.value;

      final group = ref.watch(studyGroupProvider(groupId)).asData?.value;

      if (user == null || group == null || !group.isMember(user.uid)) {
        return Stream.value(<StudySession>[]);
      }

      return ref.watch(sessionServiceProvider).watchGroupSessions(groupId);
    });

final calendarSessionsProvider = StreamProvider.autoDispose<List<StudySession>>(
  (ref) {
    final user = ref.watch(authStateProvider).asData?.value;

    if (user == null) {
      return Stream.value(<StudySession>[]);
    }

    final service = ref.watch(sessionServiceProvider);

    final controller = StreamController<List<StudySession>>();

    final subscriptions = <String, StreamSubscription<List<StudySession>>>{};

    final sessionsByGroup = <String, List<StudySession>>{};

    bool disposed = false;

    void publish() {
      if (disposed || controller.isClosed) return;

      final sessions = sessionsByGroup.values.expand((items) => items).toList();

      sessions.sort(StudySession.compare);

      controller.add(sessions);
    }

    final membershipSubscription = FirebaseFirestore.instance
        .collection('study_groups')
        .where('memberIds', arrayContains: user.uid)
        .snapshots()
        .listen(
          (snapshot) {
            if (disposed) return;

            final groupIds = snapshot.docs
                .map((document) => document.id)
                .toSet();

            final removedGroups = subscriptions.keys
                .where((id) => !groupIds.contains(id))
                .toList();

            for (final groupId in removedGroups) {
              final subscription = subscriptions.remove(groupId);

              if (subscription != null) {
                unawaited(subscription.cancel());
              }

              sessionsByGroup.remove(groupId);
            }

            for (final groupId in groupIds) {
              if (subscriptions.containsKey(groupId)) continue;

              subscriptions[groupId] = service
                  .watchGroupSessions(groupId)
                  .listen(
                    (sessions) {
                      if (disposed || !subscriptions.containsKey(groupId)) {
                        return;
                      }

                      sessionsByGroup[groupId] = sessions;
                      publish();
                    },
                    onError: (Object error, StackTrace stackTrace) {
                      if (!disposed && subscriptions.containsKey(groupId)) {
                        sessionsByGroup.remove(groupId);
                        controller.addError(error, stackTrace);
                      }
                    },
                  );
            }

            publish();
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!disposed) {
              controller.addError(error, stackTrace);
            }
          },
        );

    ref.onDispose(() {
      disposed = true;

      unawaited(membershipSubscription.cancel());

      for (final subscription in subscriptions.values) {
        unawaited(subscription.cancel());
      }

      unawaited(controller.close());
    });

    return controller.stream;
  },
);
