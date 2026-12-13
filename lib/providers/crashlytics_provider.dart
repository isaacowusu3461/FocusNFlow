import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/crashlytics_service.dart';

final crashlyticsServiceProvider = Provider<CrashlyticsService>((ref) {
  return CrashlyticsService.firebase();
});
