import 'package:cloud_firestore/cloud_firestore.dart';

class FocusTimer {
  final String controllerId;
  final int durationSeconds;
  final int remainingSeconds;
  final String status;
  final DateTime? startedAt;
  final DateTime? updatedAt;
  final int revision;

  const FocusTimer({
    required this.controllerId,
    required this.durationSeconds,
    required this.remainingSeconds,
    required this.status,
    this.startedAt,
    this.updatedAt,
    this.revision = 0,
  });

  factory FocusTimer.initial({
    String controllerId = '',
    int durationSeconds = 1500,
  }) {
    return FocusTimer(
      controllerId: controllerId,
      durationSeconds: durationSeconds,
      remainingSeconds: durationSeconds,
      status: 'idle',
    );
  }

  factory FocusTimer.fromMap(Map<String, dynamic> data) {
    return FocusTimer(
      controllerId: data['controllerId'] as String? ?? '',
      durationSeconds: data['durationSeconds'] as int? ?? 1500,
      remainingSeconds: data['remainingSeconds'] as int? ?? 1500,
      status: data['status'] as String? ?? 'idle',
      startedAt: (data['startedAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      revision: data['revision'] as int? ?? 0,
    );
  }

  bool get isIdle => status == 'idle';

  bool get isRunning => status == 'running';

  bool get isPaused => status == 'paused';

  // Calculate the countdown without writing to Firestore every second.
  int remainingAt(DateTime now) {
    if (!isRunning || startedAt == null) {
      return remainingSeconds.clamp(0, durationSeconds).toInt();
    }

    final elapsed = now.difference(startedAt!).inSeconds;

    final safeElapsed = elapsed < 0 ? 0 : elapsed;

    return (remainingSeconds - safeElapsed).clamp(0, durationSeconds).toInt();
  }

  bool isCompletedAt(DateTime now) {
    return !isIdle && remainingAt(now) == 0;
  }

  double progressAt(DateTime now) {
    if (durationSeconds <= 0) return 0;

    return (remainingAt(now) / durationSeconds).clamp(0.0, 1.0).toDouble();
  }

  String statusAt(DateTime now) {
    if (isCompletedAt(now)) return 'completed';

    return status;
  }

  bool canControl({required String userId, required String ownerId}) {
    return userId.isNotEmpty && (userId == controllerId || userId == ownerId);
  }

  static String formatSeconds(int seconds) {
    final safeSeconds = seconds < 0 ? 0 : seconds;

    final minutes = safeSeconds ~/ 60;
    final remainder = safeSeconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${remainder.toString().padLeft(2, '0')}';
  }
}
