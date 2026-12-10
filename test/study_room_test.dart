import 'package:flutter_test/flutter_test.dart';

import 'package:focusnflow/models/study_room.dart';
import 'package:focusnflow/services/room_service.dart';

void main() {
  final now = DateTime(2026, 12, 10, 10);

  StudyRoom makeRoom({
    String id = 'room-a',
    String name = 'Library Room A',
    String building = 'University Library',
    int capacity = 10,
    int? occupancy = 4,
    bool isOpen = true,
    DateTime? updatedAt,
    bool missingTimestamp = false,
    List<String> amenities = const ['Wi-Fi', 'Whiteboard'],
  }) {
    return StudyRoom(
      id: id,
      name: name,
      building: building,
      floor: 'Floor 2',
      capacity: capacity,
      occupancy: occupancy,
      amenities: amenities,
      isOpen: isOpen,
      updatedAt: missingTimestamp ? null : updatedAt ?? now,
    );
  }

  group('Room occupancy classification', () {
    test('Available room is classified correctly', () {
      final room = makeRoom(occupancy: 4);

      expect(room.statusAt(now), RoomStatus.available);
    });

    test('Empty room is available', () {
      final room = makeRoom(occupancy: 0);

      expect(room.statusAt(now), RoomStatus.available);
    });

    test('80 percent occupancy is nearly full', () {
      final room = makeRoom(occupancy: 8);

      expect(room.statusAt(now), RoomStatus.nearlyFull);
    });

    test('Maximum occupancy is full', () {
      final room = makeRoom(occupancy: 10);

      expect(room.statusAt(now), RoomStatus.full);
    });

    test('Closed room is unavailable', () {
      final room = makeRoom(isOpen: false, occupancy: 0);

      expect(room.statusAt(now), RoomStatus.unavailable);
    });

    test('Missing occupancy is unknown', () {
      final room = makeRoom(occupancy: null);

      expect(room.statusAt(now), RoomStatus.unknown);
    });

    test('Negative occupancy is unknown', () {
      final room = makeRoom(occupancy: -1);

      expect(room.statusAt(now), RoomStatus.unknown);
    });

    test('Occupancy above capacity is unknown', () {
      final room = makeRoom(occupancy: 11);

      expect(room.statusAt(now), RoomStatus.unknown);
    });

    test('Zero capacity is unknown', () {
      final room = makeRoom(capacity: 0, occupancy: 0);

      expect(room.statusAt(now), RoomStatus.unknown);
    });

    test('Missing timestamp is unknown', () {
      final room = makeRoom(missingTimestamp: true);

      expect(room.statusAt(now), RoomStatus.unknown);
    });

    test('Old occupancy information is stale', () {
      final room = makeRoom(
        updatedAt: now.subtract(const Duration(minutes: 6)),
      );

      expect(room.statusAt(now), RoomStatus.stale);
    });

    test('Freshness boundary is handled correctly', () {
      final room = makeRoom(
        updatedAt: now.subtract(const Duration(minutes: 5)),
      );

      expect(room.statusAt(now), RoomStatus.available);

      expect(
        room.statusAt(now.add(const Duration(seconds: 1))),
        RoomStatus.stale,
      );
    });

    test('Unexpected future timestamp is unknown', () {
      final room = makeRoom(updatedAt: now.add(const Duration(minutes: 10)));

      expect(room.statusAt(now), RoomStatus.unknown);
    });

    test('Available seats are calculated correctly', () {
      final room = makeRoom(occupancy: 4);

      expect(room.availableSeatsAt(now), 6);
    });

    test('Stale rooms do not report available seats', () {
      final room = makeRoom(
        updatedAt: now.subtract(const Duration(minutes: 10)),
      );

      expect(room.availableSeatsAt(now), isNull);
    });
  });

  group('Room filtering', () {
    late List<StudyRoom> rooms;

    setUp(() {
      rooms = [
        makeRoom(),
        makeRoom(
          id: 'room-b',
          name: 'Student Center Room B',
          building: 'Student Center',
          capacity: 20,
          occupancy: 20,
          amenities: ['Wi-Fi', 'Monitor'],
        ),
        makeRoom(
          id: 'room-c',
          name: 'Quiet Room',
          capacity: 6,
          occupancy: 2,
          amenities: ['Wi-Fi', 'Quiet Space'],
        ),
        makeRoom(id: 'room-d', name: 'Closed Room', isOpen: false),
        makeRoom(
          id: 'room-e',
          name: 'Stale Room',
          updatedAt: now.subtract(const Duration(minutes: 10)),
        ),
      ];
    });

    test('Search matches building case-insensitively', () {
      final result = RoomService.filterRooms(
        rooms,
        search: 'student CENTER',
        now: now,
      );

      expect(result.length, 1);
      expect(result.first.id, 'room-b');
    });

    test('Minimum capacity filter works', () {
      final result = RoomService.filterRooms(
        rooms,
        minimumCapacity: 12,
        now: now,
      );

      expect(result.length, 1);
      expect(result.first.id, 'room-b');
    });

    test('All selected amenities must match', () {
      final result = RoomService.filterRooms(
        rooms,
        amenities: {'Wi-Fi', 'Quiet Space'},
        now: now,
      );

      expect(result.length, 1);
      expect(result.first.id, 'room-c');
    });

    test('Available-only excludes full and uncertain rooms', () {
      final result = RoomService.filterRooms(
        rooms,
        availableOnly: true,
        now: now,
      );

      expect(result.map((room) => room.id).toList(), ['room-a', 'room-c']);
    });

    test('Combined filters use AND logic', () {
      final result = RoomService.filterRooms(
        rooms,
        search: 'library',
        minimumCapacity: 8,
        amenities: {'Whiteboard'},
        availableOnly: true,
        now: now,
      );

      expect(result.length, 1);
      expect(result.first.id, 'room-a');
    });
  });
}
