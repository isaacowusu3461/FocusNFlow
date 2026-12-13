import 'analytics_service.dart';

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/study_session.dart';

class SessionException implements Exception {
  final String message;

  const SessionException(this.message);

  @override
  String toString() => message;
}

class SessionService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  SessionService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  User _requireUser() {
    final user = _auth.currentUser;

    if (user == null) {
      throw const SessionException('You must be signed in.');
    }

    return user;
  }

  DocumentReference<Map<String, dynamic>> _group(String groupId) {
    return _firestore.collection('study_groups').doc(groupId);
  }

  CollectionReference<Map<String, dynamic>> _sessions(String groupId) {
    return _group(groupId).collection('sessions');
  }

  static String? validateTitle(String? value) {
    final title = value?.trim() ?? '';

    if (title.length < 3) {
      return 'Enter at least 3 characters.';
    }

    if (title.length > 80) {
      return 'Title cannot exceed 80 characters.';
    }

    return null;
  }

  static String? validateDescription(String? value) {
    if ((value?.trim().length ?? 0) > 500) {
      return 'Description cannot exceed 500 characters.';
    }

    return null;
  }

  static String? validateLocation(String? value) {
    final location = value?.trim() ?? '';

    if (location.length < 2) {
      return 'Enter a valid meeting location.';
    }

    if (location.length > 120) {
      return 'Location cannot exceed 120 characters.';
    }

    return null;
  }

  static String? validateSchedule({
    required DateTime startAt,
    required DateTime endAt,
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();

    if (!startAt.isAfter(currentTime)) {
      return 'The session must start in the future.';
    }

    if (!endAt.isAfter(startAt)) {
      return 'End time must be after start time.';
    }

    final duration = endAt.difference(startAt);

    if (duration < const Duration(minutes: 15)) {
      return 'A session must last at least 15 minutes.';
    }

    if (duration > const Duration(hours: 8)) {
      return 'A session cannot exceed 8 hours.';
    }

    return null;
  }

  static bool isValidResponse(String response) {
    return response == 'accepted' || response == 'declined';
  }

  static Map<String, String> initialResponses(
    List<String> memberIds,
    String organizerId,
  ) {
    return {
      for (final memberId in memberIds)
        memberId: memberId == organizerId ? 'accepted' : 'pending',
    };
  }

  static bool hasConflict({
    required DateTime startAt,
    required DateTime endAt,
    required List<StudySession> sessions,
    required String userId,
    String? excludedSessionId,
    String? excludedGroupId,
  }) {
    return sessions.any((session) {
      if (session.isCancelled) return false;

      if (session.id == excludedSessionId &&
          session.groupId == excludedGroupId) {
        return false;
      }

      if (session.responseFor(userId) != 'accepted') {
        return false;
      }

      return StudySession.overlaps(
        firstStart: startAt,
        firstEnd: endAt,
        secondStart: session.startAt,
        secondEnd: session.endAt,
      );
    });
  }

  static bool fitsAvailability({
    required DateTime startAt,
    required DateTime endAt,
    required Map<String, dynamic> preferences,
  }) {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    final days = preferences['availableDays'];

    // No selected days means availability has not been set.
    if (days is! List || days.isEmpty) {
      return true;
    }

    final start = startAt.toLocal();
    final end = endAt.toLocal();

    if (start.year != end.year ||
        start.month != end.month ||
        start.day != end.day) {
      return false;
    }

    if (!days.contains(weekdays[start.weekday - 1])) {
      return false;
    }

    final availableStart = preferences['studyStartMinutes'] as int? ?? 540;

    final availableEnd = preferences['studyEndMinutes'] as int? ?? 1020;

    final startMinutes = start.hour * 60 + start.minute;
    final endMinutes = end.hour * 60 + end.minute;

    return startMinutes >= availableStart && endMinutes <= availableEnd;
  }

  Stream<List<StudySession>> watchGroupSessions(String groupId) {
    _requireUser();

    return _sessions(groupId).orderBy('startAt').snapshots().map((snapshot) {
      final sessions = snapshot.docs.map((document) {
        return StudySession.fromMap(document.id, document.data());
      }).toList();

      sessions.sort(StudySession.compare);

      return sessions;
    });
  }

  // Read sessions only from groups the current user belongs to.
  Future<List<StudySession>> getMySessions() async {
    final user = _requireUser();

    final groups = await _firestore
        .collection('study_groups')
        .where('memberIds', arrayContains: user.uid)
        .get(const GetOptions(source: Source.server));

    final results = await Future.wait(
      groups.docs.map((group) async {
        final snapshot = await _sessions(group.id)
            .get(const GetOptions(source: Source.server));

        return snapshot.docs.map((document) {
          return StudySession.fromMap(document.id, document.data());
        }).toList();
      }),
    );

    final sessions = results.expand((items) => items).toList();

    sessions.sort(StudySession.compare);

    return sessions;
  }

  Future<void> _checkConflict({
    required DateTime startAt,
    required DateTime endAt,
    String? excludedSessionId,
    String? excludedGroupId,
  }) async {
    final user = _requireUser();
    final sessions = await getMySessions();

    if (hasConflict(
      startAt: startAt,
      endAt: endAt,
      sessions: sessions,
      userId: user.uid,
      excludedSessionId: excludedSessionId,
      excludedGroupId: excludedGroupId,
    )) {
      throw const SessionException(
        'This session conflicts with an accepted study session.',
      );
    }
  }

  void _validateDetails({
    required String title,
    required String description,
    required String location,
    required DateTime startAt,
    required DateTime endAt,
  }) {
    final error =
        validateTitle(title) ??
        validateDescription(description) ??
        validateLocation(location) ??
        validateSchedule(startAt: startAt, endAt: endAt);

    if (error != null) {
      throw SessionException(error);
    }
  }

  Future<void> proposeSession({
    required String groupId,
    required String title,
    required String description,
    required String location,
    required DateTime startAt,
    required DateTime endAt,
  }) async {
    final user = _requireUser();

    _validateDetails(
      title: title,
      description: description,
      location: location,
      startAt: startAt,
      endAt: endAt,
    );

    await _checkConflict(startAt: startAt, endAt: endAt);

    final reference = _sessions(groupId).doc();

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(_group(groupId));
      final group = snapshot.data();

      if (group == null) {
        throw const SessionException('This study group no longer exists.');
      }

      final members = List<String>.from(group['memberIds']);
      final names = Map<String, String>.from(group['memberNames']);

      if (!members.contains(user.uid)) {
        throw const SessionException(
          'Only group members can propose sessions.',
        );
      }

      transaction.set(reference, {
        'groupId': groupId,
        'title': title.trim(),
        'description': description.trim(),
        'location': location.trim(),
        'organizerId': user.uid,
        'organizerName': names[user.uid],
        'startAt': Timestamp.fromDate(startAt),
        'endAt': Timestamp.fromDate(endAt),
        'responses': initialResponses(members, user.uid),
        'status': 'active',
        'revision': 1,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    unawaited(AnalyticsService.firebase().studySessionCreated());
  }

  Future<void> respond({
    required StudySession session,
    required String response,
  }) async {
    final user = _requireUser();

    if (!isValidResponse(response)) {
      throw const SessionException('Invalid session response.');
    }

    if (response == 'accepted') {
      await _checkConflict(
        startAt: session.startAt,
        endAt: session.endAt,
        excludedSessionId: session.id,
        excludedGroupId: session.groupId,
      );
    }

    final reference = _sessions(session.groupId).doc(session.id);

    await _firestore.runTransaction((transaction) async {
      final groupSnapshot = await transaction.get(_group(session.groupId));

      final sessionSnapshot = await transaction.get(reference);

      final group = groupSnapshot.data();
      final data = sessionSnapshot.data();

      if (group == null || data == null) {
        throw const SessionException('This session is no longer available.');
      }

      if (!(group['memberIds'] as List).contains(user.uid)) {
        throw const SessionException('You are no longer a group member.');
      }

      final current = StudySession.fromMap(session.id, data);

      if (current.isCancelled || !current.startAt.isAfter(DateTime.now())) {
        throw const SessionException(
          'This session is no longer accepting responses.',
        );
      }

      if (current.revision != session.revision) {
        throw const SessionException(
          'The session was revised. Review the new details.',
        );
      }

      if (current.isOrganizer(user.uid)) {
        throw const SessionException(
          'Organizers must revise or cancel their session.',
        );
      }

      final responses = Map<String, String>.from(current.responses);

      responses[user.uid] = response;

      transaction.update(reference, {
        'responses': responses,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> reviseSession({
    required StudySession session,
    required String title,
    required String description,
    required String location,
    required DateTime startAt,
    required DateTime endAt,
  }) async {
    final user = _requireUser();

    _validateDetails(
      title: title,
      description: description,
      location: location,
      startAt: startAt,
      endAt: endAt,
    );

    await _checkConflict(
      startAt: startAt,
      endAt: endAt,
      excludedSessionId: session.id,
      excludedGroupId: session.groupId,
    );

    final reference = _sessions(session.groupId).doc(session.id);

    await _firestore.runTransaction((transaction) async {
      final groupSnapshot = await transaction.get(_group(session.groupId));

      final sessionSnapshot = await transaction.get(reference);

      final group = groupSnapshot.data();
      final data = sessionSnapshot.data();

      if (group == null || data == null) {
        throw const SessionException('This session is no longer available.');
      }

      final current = StudySession.fromMap(session.id, data);
      final members = List<String>.from(group['memberIds']);

      if (!members.contains(user.uid) || !current.isOrganizer(user.uid)) {
        throw const SessionException(
          'Only the session organizer can revise it.',
        );
      }

      if (current.isCancelled ||
          !current.startAt.isAfter(DateTime.now()) ||
          current.revision != session.revision) {
        throw const SessionException('This session cannot be revised.');
      }

      transaction.update(reference, {
        'title': title.trim(),
        'description': description.trim(),
        'location': location.trim(),
        'startAt': Timestamp.fromDate(startAt),
        'endAt': Timestamp.fromDate(endAt),
        'responses': initialResponses(members, user.uid),
        'revision': current.revision + 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> cancelSession(StudySession session) async {
    final user = _requireUser();

    final reference = _sessions(session.groupId).doc(session.id);

    await _firestore.runTransaction((transaction) async {
      final groupSnapshot = await transaction.get(_group(session.groupId));

      final sessionSnapshot = await transaction.get(reference);

      final group = groupSnapshot.data();
      final data = sessionSnapshot.data();

      if (group == null || data == null) {
        throw const SessionException('This session is no longer available.');
      }

      final current = StudySession.fromMap(session.id, data);

      final isMember = (group['memberIds'] as List).contains(user.uid);

      final isGroupOwner = group['ownerId'] == user.uid;

      if (!isMember || (!current.isOrganizer(user.uid) && !isGroupOwner)) {
        throw const SessionException('You cannot cancel this session.');
      }

      if (current.isCancelled || !current.startAt.isAfter(DateTime.now())) {
        throw const SessionException('This session cannot be cancelled.');
      }

      transaction.update(reference, {
        'status': 'cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  static String errorMessage(Object error) {
    if (error is SessionException) {
      return error.message;
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission for this action.';

        case 'unavailable':
          return 'Connect to the internet and try again.';

        case 'aborted':
          return 'The session changed. Please try again.';

        case 'not-found':
          return 'This session is no longer available.';
      }
    }

    return 'Unable to complete the session request.';
  }
}
