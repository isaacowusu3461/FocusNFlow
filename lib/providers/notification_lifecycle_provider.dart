import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/notification_lifecycle_service.dart';
import 'messaging_provider.dart';

final notificationLifecycleServiceProvider =
    Provider<NotificationLifecycleService>((ref) {
      final messagingService = ref.watch(messagingServiceProvider);

      return NotificationLifecycleService(messagingService: messagingService);
    });
