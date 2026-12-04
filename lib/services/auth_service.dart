import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

class AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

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

  // Create a missing profile without overwriting existing data.
  Future<void> ensureUserProfile(User user, {String? name}) async {
    final reference = _firestore.collection('users').doc(user.uid);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);

      if (!snapshot.exists) {
        final profile = AppUser(
          uid: user.uid,
          displayName:
              name ??
              user.displayName ??
              user.email?.split('@').first ??
              'Student',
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
    await _auth.signOut();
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
          return 'Incorrect email or password.';

        case 'user-disabled':
          return 'This account has been disabled.';

        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';

        case 'network-request-failed':
          return 'Network unavailable. Check your connection.';

        case 'operation-not-allowed':
          return 'This sign-in method is not enabled.';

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
