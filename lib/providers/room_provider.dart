import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/study_room.dart';
import '../services/room_service.dart';

final roomServiceProvider = Provider<RoomService>((ref) {
  return RoomService();
});

final studyRoomsProvider = StreamProvider.autoDispose<List<StudyRoom>>((ref) {
  return ref.watch(roomServiceProvider).watchRooms();
});

// Recalculate room freshness every ten seconds.
final roomClockProvider = StreamProvider.autoDispose<DateTime>((ref) async* {
  yield DateTime.now();

  yield* Stream<DateTime>.periodic(
    const Duration(seconds: 10),
    (_) => DateTime.now(),
  );
});
