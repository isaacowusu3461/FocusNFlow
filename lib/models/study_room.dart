import 'package:cloud_firestore/cloud_firestore.dart';

enum RoomStatus { available, nearlyFull, full, unavailable, stale, unknown }

class StudyRoom {
  final String id;
  final String name;
  final String building;
  final String floor;
  final int capacity;
  final int? occupancy;
  final List<String> amenities;
  final bool isOpen;
  final DateTime? updatedAt;
  final double mapX;
  final double mapY;

  const StudyRoom({
    required this.id,
    required this.name,
    required this.building,
    required this.floor,
    required this.capacity,
    required this.occupancy,
    required this.amenities,
    required this.isOpen,
    required this.updatedAt,
    this.mapX = 0.5,
    this.mapY = 0.5,
  });

  static const freshnessLimit = Duration(minutes: 5);

  factory StudyRoom.fromMap(String id, Map<String, dynamic> data) {
    return StudyRoom(
      id: id,
      name: data['name'] as String? ?? 'Unknown Room',
      building: data['building'] as String? ?? '',
      floor: data['floor'] as String? ?? '',
      capacity: (data['capacity'] as num?)?.toInt() ?? 0,
      occupancy: (data['occupancy'] as num?)?.toInt(),
      amenities: List<String>.from(data['amenities'] ?? []),
      isOpen: data['isOpen'] == true,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      mapX: (data['mapX'] as num?)?.toDouble() ?? 0.5,
      mapY: (data['mapY'] as num?)?.toDouble() ?? 0.5,
    );
  }

  bool get hasValidOccupancy {
    return capacity > 0 &&
        occupancy != null &&
        occupancy! >= 0 &&
        occupancy! <= capacity;
  }

  double get occupancyRatio {
    if (!hasValidOccupancy) return 0;

    return occupancy! / capacity;
  }

  RoomStatus statusAt(DateTime now) {
    // A closed room cannot be used even if seats are available.
    if (!isOpen) {
      return RoomStatus.unavailable;
    }

    if (!hasValidOccupancy || updatedAt == null) {
      return RoomStatus.unknown;
    }

    final age = now.difference(updatedAt!);

    // Reject timestamps that are unexpectedly in the future.
    if (age < const Duration(minutes: -1)) {
      return RoomStatus.unknown;
    }

    // Old occupancy information should not be treated as live.
    if (age > freshnessLimit) {
      return RoomStatus.stale;
    }

    if (occupancy! == capacity) {
      return RoomStatus.full;
    }

    if (occupancyRatio >= 0.8) {
      return RoomStatus.nearlyFull;
    }

    return RoomStatus.available;
  }

  RoomStatus get status => statusAt(DateTime.now());

  int? availableSeatsAt(DateTime now) {
    final currentStatus = statusAt(now);

    if (currentStatus != RoomStatus.available &&
        currentStatus != RoomStatus.nearlyFull &&
        currentStatus != RoomStatus.full) {
      return null;
    }

    return capacity - occupancy!;
  }

  String get statusLabel {
    return switch (status) {
      RoomStatus.available => 'Available',
      RoomStatus.nearlyFull => 'Nearly Full',
      RoomStatus.full => 'Full',
      RoomStatus.unavailable => 'Unavailable',
      RoomStatus.stale => 'Stale Data',
      RoomStatus.unknown => 'Unknown',
    };
  }
}
