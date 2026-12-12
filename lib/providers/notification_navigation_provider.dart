import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/notification_navigation_service.dart';

final notificationNavigationServiceProvider =
    Provider<NotificationNavigationService>((ref) {
      return NotificationNavigationService();
    });
