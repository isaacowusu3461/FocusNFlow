import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/study_room.dart';

class RoomService {
  final FirebaseFirestore _firestore;

  RoomService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  // Listen for room changes instead of repeatedly fetching data.
  Stream<List<StudyRoom>> watchRooms() {
    return _firestore
        .collection('study_rooms')
        .orderBy('building')
        .orderBy('name')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((document) {
            return StudyRoom.fromMap(document.id, document.data());
          }).toList();
        });
  }

  // Query rooms that meet the minimum capacity requirement.
  Stream<List<StudyRoom>> watchOpenRoomsByCapacity(int minimumCapacity) {
    return _firestore
        .collection('study_rooms')
        .where('isOpen', isEqualTo: true)
        .where('capacity', isGreaterThanOrEqualTo: minimumCapacity)
        .orderBy('capacity')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((document) {
            return StudyRoom.fromMap(document.id, document.data());
          }).toList();
        });
  }

  static List<StudyRoom> filterRooms(
    List<StudyRoom> rooms, {
    String search = '',
    int minimumCapacity = 0,
    Set<String> amenities = const {},
    bool availableOnly = false,
    DateTime? now,
  }) {
    final query = search.trim().toLowerCase();
    final currentTime = now ?? DateTime.now();

    return rooms.where((room) {
      final searchableText = '${room.name} ${room.building} ${room.floor}'
          .toLowerCase();

      final matchesSearch = searchableText.contains(query);

      final matchesCapacity = room.capacity >= minimumCapacity;

      final matchesAmenities = amenities.every(room.amenities.contains);

      final status = room.statusAt(currentTime);

      final matchesAvailability =
          !availableOnly ||
          status == RoomStatus.available ||
          status == RoomStatus.nearlyFull;

      return matchesSearch &&
          matchesCapacity &&
          matchesAmenities &&
          matchesAvailability;
    }).toList();
  }
}
