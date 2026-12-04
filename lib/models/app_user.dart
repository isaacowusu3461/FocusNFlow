import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String displayName;
  final String email;
  final String photoUrl;
  final List<String> courses;
  final Map<String, dynamic> preferences;

  const AppUser({
    required this.uid,
    required this.displayName,
    required this.email,
    this.photoUrl = '',
    this.courses = const [],
    this.preferences = const {},
  });

  // Convert Firestore data into a user object.
  factory AppUser.fromMap(Map<String, dynamic> data) {
    return AppUser(
      uid: data['uid'] as String,
      displayName: data['displayName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      photoUrl: data['photoUrl'] as String? ?? '',
      courses: List<String>.from(data['courses'] ?? []),
      preferences: Map<String, dynamic>.from(data['preferences'] ?? {}),
    );
  }

  // Prepare a new user profile for Firestore.
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'displayName': displayName,
      'email': email,
      'photoUrl': photoUrl,
      'courses': courses,
      'preferences': preferences,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
