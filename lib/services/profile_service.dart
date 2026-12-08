import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  ProfileService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  Future<void> updateProfile({
    required String displayName,
    required List<String> courses,
    required Map<String, dynamic> preferences,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('You must be signed in.');
    }

    final name = displayName.trim();

    if (name.length < 2 || name.length > 80) {
      throw ArgumentError('Invalid display name.');
    }

    final normalizedCourses = normalizeCourses(courses);

    // Update only editable fields in the existing profile.
    await _firestore.collection('users').doc(user.uid).update({
      'displayName': name,
      'courses': normalizedCourses,
      'preferences': preferences,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Remove empty courses and duplicate course codes.
  static List<String> normalizeCourses(List<String> courses) {
    return courses
        .map((course) => course.trim().toUpperCase())
        .where((course) => course.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
  }

  static bool isValidCourse(String course) {
    return RegExp(r'^[A-Z]{2,8}\s?[0-9]{3,5}[A-Z]?$')
        .hasMatch(course.trim().toUpperCase());
  }

  static bool isValidAvailability(int startMinutes, int endMinutes) {
    return startMinutes >= 0 && endMinutes < 1440 && startMinutes < endMinutes;
  }
}
