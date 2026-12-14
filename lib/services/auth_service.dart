import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/app_user.dart';

class AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  final Future<void> Function()? beforeLogout;
  final VoidCallback? afterLogout;
  final VoidCallback? onLogoutFailed;

  static Future<void>? _googleInitialization;

  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    this.beforeLogout,
    this.afterLogout,
    this.onLogoutFailed,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Initialize Google Sign-In only when it is needed.
  Future<void> _initializeGoogleSignIn() async {
    try {
      await (_googleInitialization ??= GoogleSignIn.instance.initialize());
    } catch (_) {
      _googleInitialization = null;
      rethrow;
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw Exception('Unable to create your account.');
    }

    await user.updateDisplayName(name.trim());

    // Create the student's Firestore profile.
    await ensureUserProfile(user, name: name.trim());
  }

  Future<void> login({required String email, required String password}) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user != null) {
      await ensureUserProfile(user);
    }
  }

  // Authenticate the user with their Google account.
  Future<bool> signInWithGoogle() async {
    try {
      UserCredential credential;

      if (kIsWeb) {
        final provider = GoogleAuthProvider();

        provider.setCustomParameters({'prompt': 'select_account'});

        credential = await _auth.signInWithPopup(provider);
      } else {
        await _initializeGoogleSignIn();

        final googleSignIn = GoogleSignIn.instance;

        if (!googleSignIn.supportsAuthenticate()) {
          throw FirebaseAuthException(code: 'google-sign-in-unsupported');
        }

        final googleUser = await googleSignIn.authenticate();

        final googleAuth = googleUser.authentication;

        final idToken = googleAuth.idToken;

        if (idToken == null || idToken.isEmpty) {
          throw FirebaseAuthException(code: 'missing-google-token');
        }

        final googleCredential = GoogleAuthProvider.credential(
          idToken: idToken,
        );

        credential = await _auth.signInWithCredential(googleCredential);
      }

      final user = credential.user;

      if (user == null) {
        throw FirebaseAuthException(code: 'google-sign-in-failed');
      }

      // Preserve existing profile information when signing in again.
      await ensureUserProfile(user);

      return true;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return false;
      }

      rethrow;
    } on FirebaseAuthException catch (error) {
      if (error.code == 'popup-closed-by-user' ||
          error.code == 'cancelled-popup-request') {
        return false;
      }

      rethrow;
    }
  }

  // Create a missing profile without overwriting existing data.
  Future<void> ensureUserProfile(User user, {String? name}) async {
    final reference = _firestore.collection('users').doc(user.uid);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);

      if (!snapshot.exists) {
        String displayName =
            (name ??
                    user.displayName ??
                    user.email?.split('@').first ??
                    'Student')
                .trim();

        // Keep the name within the Firestore validation limits.
        if (displayName.length < 2) {
          displayName = 'Student';
        }

        if (displayName.length > 80) {
          displayName = displayName.substring(0, 80);
        }

        final profile = AppUser(
          uid: user.uid,
          displayName: displayName,
          email: user.email ?? '',
          photoUrl: user.photoURL ?? '',
        );

        transaction.set(reference, profile.toMap());
      }
    });
  }

  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      // Avoid revealing whether an email has an account.
      if (error.code != 'user-not-found') {
        rethrow;
      }
    }
  }

  Future<void> logout() async {
    final user = _auth.currentUser;

    final usesGoogle =
        user?.providerData.any(
          (provider) => provider.providerId == 'google.com',
        ) ??
        false;

    try {
      // Remove the device registration while the user
      // still has permission to update Firestore.
      if (user != null) {
        try {
          await beforeLogout?.call();
        } catch (error) {
          if (kDebugMode) {
            if (error is FirebaseException) {
              debugPrint(
                '[LOGOUT] Firebase error: '
                '${error.plugin}/${error.code}',
              );
            } else {
              debugPrint('[LOGOUT] Error type: ${error.runtimeType}');
            }
          }

          throw FirebaseAuthException(code: 'notification-cleanup-failed');
        }
      }

      // Do not sign out a different account if the
      // authentication session changed during cleanup.
      if (_auth.currentUser?.uid != user?.uid) {
        throw FirebaseAuthException(code: 'authentication-session-changed');
      }

      await _auth.signOut();
    } catch (_) {
      onLogoutFailed?.call();

      rethrow;
    }

    afterLogout?.call();

    if (!kIsWeb && usesGoogle) {
      try {
        await _initializeGoogleSignIn();

        await GoogleSignIn.instance.signOut();
      } catch (error) {
        // Firebase logout has already succeeded.
        debugPrint('Google account cleanup failed.');
      }
    }
  }

  Stream<AppUser?> watchUserProfile(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((snapshot) {
      final data = snapshot.data();

      if (data == null) {
        return null;
      }

      return AppUser.fromMap(data);
    });
  }

  // Convert Firebase errors into readable messages.
  static String errorMessage(Object error) {
    if (error is GoogleSignInException) {
      switch (error.code) {
        case GoogleSignInExceptionCode.canceled:
          return 'Google Sign-In was canceled.';

        case GoogleSignInExceptionCode.interrupted:
          return 'Google Sign-In was interrupted. Please try again.';

        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          return 'Google Sign-In is not configured correctly.';

        default:
          return 'Unable to sign in with Google. Please try again.';
      }
    }

    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'email-already-in-use':
          return 'An account already exists with this email.';

        case 'invalid-email':
          return 'Please enter a valid email address.';

        case 'weak-password':
          return 'Please choose a stronger password.';

        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Incorrect email or password, or invalid sign-in credentials.';

        case 'user-disabled':
          return 'This account has been disabled.';

        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';

        case 'network-request-failed':
          return 'Network unavailable. Check your connection.';

        case 'operation-not-allowed':
          return 'This sign-in method is not enabled.';

        case 'account-exists-with-different-credential':
          return 'An account already exists with this email. '
              'Please use your original sign-in method.';

        case 'credential-already-in-use':
          return 'This Google account is already linked to another account.';

        case 'missing-google-token':
          return 'Unable to verify your Google account.';

        case 'google-sign-in-unsupported':
          return 'Google Sign-In is not supported on this device.';

        case 'google-sign-in-failed':
          return 'Google Sign-In failed. Please try again.';

        case 'popup-blocked':
          return 'Allow pop-ups in your browser and try again.';

        case 'notification-cleanup-failed':
          return 'Unable to securely unregister this device. '
              'Check your internet connection and try signing out again.';

        case 'authentication-session-changed':
          return 'Your authentication session has changed. '
              'Please try again.';

        default:
          return 'Authentication failed. Please try again.';
      }
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to perform this action.';

        case 'unavailable':
          return 'The service is unavailable. Please try again.';

        default:
          return 'Unable to complete the request. Please try again.';
      }
    }

    return 'Something went wrong. Please try again.';
  }
}
