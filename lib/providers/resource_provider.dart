import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/study_resource.dart';
import '../services/resource_service.dart';
import 'auth_provider.dart';
import 'group_provider.dart';

final resourceServiceProvider = Provider<ResourceService>(
  (ref) => ResourceService(),
);

final groupResourcesProvider = StreamProvider.autoDispose
    .family<List<StudyResource>, String>((ref, groupId) {
      final user = ref.watch(authStateProvider).asData?.value;

      final group = ref.watch(studyGroupProvider(groupId)).asData?.value;

      if (user == null || group == null || !group.isMember(user.uid)) {
        return Stream.value(<StudyResource>[]);
      }

      return ref.watch(resourceServiceProvider).watchResources(groupId);
    });
