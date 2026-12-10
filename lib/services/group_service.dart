
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/study_group.dart';
import 'profile_service.dart';

class GroupException implements Exception {
  final String message;

  const GroupException(this.message);

  @override
  String toString() => message;
}

class GroupService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  GroupService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore =
            firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _groups =>
      _firestore.collection('study_groups');

  User _requireUser() {
    final user = _auth.currentUser;

    if (user == null) {
      throw const GroupException(
        'You must be signed in.',
      );
    }

    return user;
  }

  static String normalizeCourse(String course) {
    return course
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceFirstMapped(
          RegExp(r'^([A-Z]+)([0-9])'),
          (match) => '${match[1]} ${match[2]}',
        );
  }

  static String? validateName(String? value) {
    final name = value?.trim() ?? '';

    if (name.length < 3) {
      return 'Group name must contain at least 3 characters';
    }

    if (name.length > 60) {
      return 'Group name cannot exceed 60 characters';
    }

    return null;
  }

  static String? validateDescription(String? value) {
    final description = value?.trim() ?? '';

    if (description.length < 10) {
      return 'Enter a description of at least 10 characters';
    }

    if (description.length > 500) {
      return 'Description cannot exceed 500 characters';
    }

    return null;
  }

  static String? validateCourse(String? value) {
    final course = normalizeCourse(value ?? '');

    if (!ProfileService.isValidCourse(course)) {
      return 'Enter a valid course code';
    }

    return null;
  }

  static bool isValidCapacity(int capacity) {
    return capacity >= 2 && capacity <= 20;
  }

  Stream<List<StudyGroup>> watchGroups() {
    return _groups
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((document) {
        return StudyGroup.fromMap(
          document.id,
          document.data(),
        );
      }).toList();
    });
  }

  Stream<List<StudyGroup>> watchGroupsByCourse(
    String courseCode,
  ) {
    return _groups
        .where(
          'courseCode',
          isEqualTo: normalizeCourse(courseCode),
        )
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((document) {
        return StudyGroup.fromMap(
          document.id,
          document.data(),
        );
      }).toList();
    });
  }

  Stream<List<StudyGroup>> watchMyGroups() {
    final user = _requireUser();

    return _groups
        .where('memberIds', arrayContains: user.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((document) {
        return StudyGroup.fromMap(
          document.id,
          document.data(),
        );
      }).toList();
    });
  }

  Stream<StudyGroup?> watchGroup(String groupId) {
    return _groups.doc(groupId).snapshots().map(
      (snapshot) {
        if (!snapshot.exists) return null;

        return StudyGroup.fromMap(
          snapshot.id,
          snapshot.data()!,
        );
      },
    );
  }

  Future<String> createGroup({
    required String name,
    required String description,
    required String courseCode,
    required int maxMembers,
  }) async {
    final user = _requireUser();

    final validationError =
        validateName(name) ??
        validateDescription(description) ??
        validateCourse(courseCode);

    if (validationError != null) {
      throw GroupException(validationError);
    }

    if (!isValidCapacity(maxMembers)) {
      throw const GroupException(
        'Group capacity must be between 2 and 20.',
      );
    }

    final course = normalizeCourse(courseCode);
    final reference = _groups.doc();

    await _firestore.runTransaction((transaction) async {
      final profile = await transaction.get(
        _firestore.collection('users').doc(user.uid),
      );

      if (!profile.exists) {
        throw const GroupException(
          'Complete your profile before creating a group.',
        );
      }

      final data = profile.data()!;

      final courses = List<String>.from(
        data['courses'] ?? [],
      ).map(normalizeCourse);

      if (!courses.contains(course)) {
        throw const GroupException(
          'Add this course to your profile first.',
        );
      }

      final displayName =
          data['displayName'] as String? ?? 'Student';

      // The creator becomes the first member.
      transaction.set(reference, {
        'name': name.trim(),
        'description': description.trim(),
        'courseCode': course,
        'ownerId': user.uid,
        'ownerName': displayName,
        'maxMembers': maxMembers,
        'memberIds': [user.uid],
        'memberNames': {
          user.uid: displayName,
        },
        'memberCount': 1,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    return reference.id;
  }

  Future<void> joinGroup(String groupId) async {
    final user = _requireUser();

    final reference = _groups.doc(groupId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);

      final profile = await transaction.get(
        _firestore.collection('users').doc(user.uid),
      );

      if (!snapshot.exists) {
        throw const GroupException(
          'This study group no longer exists.',
        );
      }

      if (!profile.exists) {
        throw const GroupException(
          'Complete your profile before joining.',
        );
      }

      final group = StudyGroup.fromMap(
        snapshot.id,
        snapshot.data()!,
      );

      if (group.isMember(user.uid)) {
        throw const GroupException(
          'You are already a member of this group.',
        );
      }

      if (group.isFull) {
        throw const GroupException(
          'This study group is full.',
        );
      }

      final profileData = profile.data()!;

      final courses = List<String>.from(
        profileData['courses'] ?? [],
      ).map(normalizeCourse);

      if (!courses.contains(group.courseCode)) {
        throw const GroupException(
          'Add this course to your profile before joining.',
        );
      }

      final displayName =
          profileData['displayName'] as String? ?? 'Student';

      final memberIds = [
        ...group.memberIds,
        user.uid,
      ];

      final memberNames = {
        ...group.memberNames,
        user.uid: displayName,
      };

      // Membership and count are updated together.
      transaction.update(reference, {
        'memberIds': memberIds,
        'memberNames': memberNames,
        'memberCount': memberIds.length,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> leaveGroup(String groupId) async {
    final user = _requireUser();

    await _removeMembership(
      groupId: groupId,
      requesterId: user.uid,
      targetId: user.uid,
      ownerRemoval: false,
    );
  }

  Future<void> removeMember({
    required String groupId,
    required String memberId,
  }) async {
    final user = _requireUser();

    await _removeMembership(
      groupId: groupId,
      requesterId: user.uid,
      targetId: memberId,
      ownerRemoval: true,
    );
  }

  Future<void> _removeMembership({
    required String groupId,
    required String requesterId,
    required String targetId,
    required bool ownerRemoval,
  }) async {
    final reference = _groups.doc(groupId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);

      if (!snapshot.exists) {
        throw const GroupException(
          'This study group no longer exists.',
        );
      }

      final group = StudyGroup.fromMap(
        snapshot.id,
        snapshot.data()!,
      );

      if (targetId == group.ownerId) {
        throw const GroupException(
          'The group owner cannot leave or be removed.',
        );
      }

      if (ownerRemoval &&
          !group.canRemoveMember(
            requesterId,
            targetId,
          )) {
        throw const GroupException(
          'Only the owner can remove other members.',
        );
      }

      if (!ownerRemoval &&
          (requesterId != targetId ||
              !group.canLeave(requesterId))) {
        throw const GroupException(
          'You cannot leave this group.',
        );
      }

      final memberIds = List<String>.from(
        group.memberIds,
      )..remove(targetId);

      final memberNames = Map<String, String>.from(
        group.memberNames,
      )..remove(targetId);

      transaction.update(reference, {
        'memberIds': memberIds,
        'memberNames': memberNames,
        'memberCount': memberIds.length,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static List<StudyGroup> filterGroups(
    List<StudyGroup> groups, {
    required String userId,
    String search = '',
    String courseCode = '',
    bool myGroupsOnly = false,
    bool availableOnly = false,
  }) {
    final query = search.trim().toLowerCase();

    return groups.where((group) {
      final searchableText =
          '${group.name} ${group.description} '
          '${group.courseCode} ${group.ownerName}'
              .toLowerCase();

      final matchesSearch =
          searchableText.contains(query);

      final matchesCourse = courseCode.isEmpty ||
          group.courseCode == normalizeCourse(courseCode);

      final matchesMembership = !myGroupsOnly ||
          group.isMember(userId);

      final matchesAvailability =
          !availableOnly || group.canJoin(userId);

      return matchesSearch &&
          matchesCourse &&
          matchesMembership &&
          matchesAvailability;
    }).toList();
  }

  static String errorMessage(Object error) {
    if (error is GroupException) {
      return error.message;
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission '
              'to perform this action.';
        case 'unavailable':
          return 'Network unavailable. '
              'Check your connection and try again.';
        case 'aborted':
          return 'The group changed during your request. '
              'Please try again.';
        case 'not-found':
          return 'This group no longer exists.';
      }
    }

    return 'Unable to complete the request. '
        'Please try again.';
  }
}
