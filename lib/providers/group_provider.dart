
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/study_group.dart';
import '../services/group_service.dart';
import 'auth_provider.dart';

final groupServiceProvider = Provider<GroupService>((ref) {
  return GroupService();
});

final studyGroupsProvider =
    StreamProvider.autoDispose<List<StudyGroup>>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;

  if (user == null) {
    return Stream.value(<StudyGroup>[]);
  }

  return ref.watch(groupServiceProvider).watchGroups();
});

final myStudyGroupsProvider =
    StreamProvider.autoDispose<List<StudyGroup>>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;

  if (user == null) {
    return Stream.value(<StudyGroup>[]);
  }

  return ref.watch(groupServiceProvider).watchMyGroups();
});

final studyGroupProvider =
    StreamProvider.autoDispose.family<StudyGroup?, String>(
  (ref, groupId) {
    final user =
        ref.watch(authStateProvider).asData?.value;

    if (user == null) {
      return Stream.value(null);
    }

    return ref.watch(groupServiceProvider).watchGroup(
          groupId,
        );
  },
);
