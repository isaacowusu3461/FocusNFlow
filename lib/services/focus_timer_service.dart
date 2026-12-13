import 'analytics_service.dart';

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/focus_timer.dart';
import '../models/study_group.dart';

class FocusTimerException implements Exception {
  final String message;

  const FocusTimerException(this.message);

  @override
  String toString() => message;
}

class FocusTimerService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FocusTimerService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  static const int minimumMinutes = 1;
  static const int maximumMinutes = 120;

  static bool isValidDuration(int minutes) {
    return minutes >= minimumMinutes && minutes <= maximumMinutes;
  }

  String _requireUserId() {
    final user = _auth.currentUser;

    if (user == null) {
      throw const FocusTimerException('You must be signed in.');
    }

    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> _groupRef(String groupId) {
    return _firestore.collection('study_groups').doc(groupId);
  }

  DocumentReference<Map<String, dynamic>> _timerRef(String groupId) {
    return _groupRef(groupId).collection('focus_timers').doc('current');
  }

  Stream<FocusTimer?> watchTimer(String groupId) {
    return _timerRef(groupId).snapshots().map((snapshot) {
      final data = snapshot.data();

      if (data == null) return null;

      return FocusTimer.fromMap(data);
    });
  }

  Future<StudyGroup> _readGroup(
    Transaction transaction,
    String groupId,
    String userId,
  ) async {
    final snapshot = await transaction.get(_groupRef(groupId));

    final data = snapshot.data();

    if (data == null) {
      throw const FocusTimerException(
        'This study group is no longer available.',
      );
    }

    final group = StudyGroup.fromMap(groupId, data);

    if (!group.isMember(userId)) {
      throw const FocusTimerException(
        'Only current group members can access this timer.',
      );
    }

    return group;
  }

  void _checkRevision(FocusTimer timer, int expectedRevision) {
    if (timer.revision != expectedRevision) {
      throw const FocusTimerException(
        'The timer was updated on another device. '
        'Please try again.',
      );
    }
  }

  void _checkController(FocusTimer timer, StudyGroup group, String userId) {
    if (!timer.canControl(userId: userId, ownerId: group.ownerId)) {
      throw const FocusTimerException(
        'Only the timer organizer or group owner '
        'can control this session.',
      );
    }
  }

  Future<void> startTimer({
    required String groupId,
    required int durationMinutes,
    required int expectedRevision,
  }) async {
    if (!isValidDuration(durationMinutes)) {
      throw const FocusTimerException(
        'Choose a duration between 1 and 120 minutes.',
      );
    }

    final userId = _requireUserId();
    final timerRef = _timerRef(groupId);

    await _firestore.runTransaction((transaction) async {
      final group = await _readGroup(transaction, groupId, userId);

      final snapshot = await transaction.get(timerRef);
      final data = snapshot.data();

      final current = data == null ? null : FocusTimer.fromMap(data);

      if (current != null) {
        _checkRevision(current, expectedRevision);

        if (!current.isIdle) {
          throw const FocusTimerException(
            'Reset the existing timer before starting '
            'a new session.',
          );
        }

        _checkController(current, group, userId);
      } else if (expectedRevision != 0) {
        throw const FocusTimerException(
          'The timer state has changed. Please try again.',
        );
      }

      final durationSeconds = durationMinutes * 60;

      transaction.set(timerRef, {
        'controllerId': userId,
        'durationSeconds': durationSeconds,
        'remainingSeconds': durationSeconds,
        'status': 'running',
        'startedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'revision': (current?.revision ?? 0) + 1,
      });
    });

    unawaited(
      AnalyticsService.firebase().focusTimerStarted(
        durationMinutes: durationMinutes,
        timerMode: 'shared',
      ),
    );
  }

  Future<void> pauseTimer({
    required String groupId,
    required int expectedRevision,
  }) async {
    final userId = _requireUserId();
    final timerRef = _timerRef(groupId);

    await _firestore.runTransaction((transaction) async {
      final group = await _readGroup(transaction, groupId, userId);

      final snapshot = await transaction.get(timerRef);
      final data = snapshot.data();

      if (data == null) {
        throw const FocusTimerException('No shared timer exists.');
      }

      final timer = FocusTimer.fromMap(data);

      _checkRevision(timer, expectedRevision);
      _checkController(timer, group, userId);

      if (!timer.isRunning || timer.startedAt == null) {
        throw const FocusTimerException('Only a running timer can be paused.');
      }

      final remaining = timer.remainingAt(DateTime.now());

      if (remaining <= 0) {
        throw const FocusTimerException(
          'This focus session has already finished.',
        );
      }

      transaction.update(timerRef, {
        'remainingSeconds': remaining,
        'status': 'paused',
        'startedAt': null,
        'updatedAt': FieldValue.serverTimestamp(),
        'revision': timer.revision + 1,
      });
    });
  }

  Future<void> resumeTimer({
    required String groupId,
    required int expectedRevision,
  }) async {
    final userId = _requireUserId();
    final timerRef = _timerRef(groupId);

    await _firestore.runTransaction((transaction) async {
      final group = await _readGroup(transaction, groupId, userId);

      final snapshot = await transaction.get(timerRef);
      final data = snapshot.data();

      if (data == null) {
        throw const FocusTimerException('No shared timer exists.');
      }

      final timer = FocusTimer.fromMap(data);

      _checkRevision(timer, expectedRevision);
      _checkController(timer, group, userId);

      if (!timer.isPaused || timer.remainingSeconds <= 0) {
        throw const FocusTimerException('Only a paused timer can be resumed.');
      }

      transaction.update(timerRef, {
        'status': 'running',
        'startedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'revision': timer.revision + 1,
      });
    });
  }

  Future<void> resetTimer({
    required String groupId,
    required int expectedRevision,
  }) async {
    final userId = _requireUserId();
    final timerRef = _timerRef(groupId);

    await _firestore.runTransaction((transaction) async {
      final group = await _readGroup(transaction, groupId, userId);

      final snapshot = await transaction.get(timerRef);
      final data = snapshot.data();

      if (data == null) {
        throw const FocusTimerException('No shared timer exists.');
      }

      final timer = FocusTimer.fromMap(data);

      _checkRevision(timer, expectedRevision);
      _checkController(timer, group, userId);

      transaction.update(timerRef, {
        'remainingSeconds': timer.durationSeconds,
        'status': 'idle',
        'startedAt': null,
        'updatedAt': FieldValue.serverTimestamp(),
        'revision': timer.revision + 1,
      });
    });
  }

  static String errorMessage(Object error) {
    if (error is FocusTimerException) {
      return error.message;
    }

    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'You do not have permission to '
              'perform this timer action.';

        case 'unavailable':
        case 'deadline-exceeded':
          return 'Connection unavailable. Shared timer '
              'controls require an internet connection.';

        case 'aborted':
          return 'The timer changed on another device. '
              'Please try again.';
      }
    }

    return 'Unable to update the focus timer. '
        'Please try again.';
  }
}
