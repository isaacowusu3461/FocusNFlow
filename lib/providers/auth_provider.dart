import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import 'notification_lifecycle_provider.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(
    beforeLogout: () async {
      await ref.read(notificationLifecycleServiceProvider).prepareForLogout();
    },
    afterLogout: () {
      ref.read(notificationLifecycleServiceProvider).clearSession();
    },
    onLogoutFailed: () {
      ref.read(notificationLifecycleServiceProvider).cancelLogout();
    },
  );
});

// Listen for login and logout events.
final authStateProvider = StreamProvider<User?>((ref) {
  final authService = ref.watch(authServiceProvider);

  return authService.authStateChanges;
});

// Listen for changes to the current user's profile.
final userProfileProvider = StreamProvider<AppUser?>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.asData?.value;

  if (user == null) {
    return Stream<AppUser?>.value(null);
  }

  return ref.watch(authServiceProvider).watchUserProfile(user.uid);
});
