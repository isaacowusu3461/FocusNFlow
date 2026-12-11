import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/group_message.dart';
import '../services/message_service.dart';
import 'auth_provider.dart';
import 'group_provider.dart';

final messageServiceProvider = Provider<MessageService>((ref) {
  return MessageService();
});

final groupMessagesProvider = StreamProvider.autoDispose
    .family<List<GroupMessage>, String>((ref, groupId) {
      final user = ref.watch(authStateProvider).asData?.value;

      final group = ref.watch(studyGroupProvider(groupId)).asData?.value;

      if (user == null || group == null || !group.isMember(user.uid)) {
        return Stream.value(<GroupMessage>[]);
      }

      return ref.watch(messageServiceProvider).watchMessages(groupId);
    });
