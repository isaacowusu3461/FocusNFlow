import 'package:flutter/material.dart';

import '../models/study_room.dart';

class RoomCard extends StatelessWidget {
  final StudyRoom room;
  final DateTime now;
  final VoidCallback? onTap;

  const RoomCard({
    super.key,
    required this.room,
    required this.now,
    this.onTap,
  });

  static Color statusColor(RoomStatus status) {
    return switch (status) {
      RoomStatus.available => const Color(0xFF15803D),
      RoomStatus.nearlyFull => const Color(0xFFB45309),
      RoomStatus.full => const Color(0xFFDC2626),
      RoomStatus.unavailable => const Color(0xFF475569),
      RoomStatus.stale => const Color(0xFFB45309),
      RoomStatus.unknown => const Color(0xFF64748B),
    };
  }

  static String statusText(RoomStatus status) {
    return switch (status) {
      RoomStatus.available => 'Available',
      RoomStatus.nearlyFull => 'Nearly Full',
      RoomStatus.full => 'Full',
      RoomStatus.unavailable => 'Unavailable',
      RoomStatus.stale => 'Stale Data',
      RoomStatus.unknown => 'Unknown',
    };
  }

  String get lastUpdated {
    if (room.updatedAt == null) {
      return 'No occupancy update received';
    }

    final difference = now.difference(room.updatedAt!);

    if (difference.isNegative) {
      return 'Check update timestamp';
    }

    if (difference.inMinutes < 1) {
      return 'Updated just now';
    }

    if (difference.inMinutes < 60) {
      return 'Updated ${difference.inMinutes} min ago';
    }

    if (difference.inHours < 24) {
      return 'Updated ${difference.inHours} hr ago';
    }

    return 'Updated ${difference.inDays} day(s) ago';
  }

  @override
  Widget build(BuildContext context) {
    final status = room.statusAt(now);
    final color = statusColor(status);
    final availableSeats = room.availableSeatsAt(now);

    return Card(
      elevation: 0,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.meeting_room_outlined,
                      color: Color(0xFF2563EB),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          room.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${room.building} • ${room.floor}',
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusText(status),
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.people_outline, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      availableSeats == null
                          ? 'Current occupancy unavailable'
                          : '${room.occupancy} / '
                                '${room.capacity} occupied',
                    ),
                  ),
                ],
              ),
              if (availableSeats != null) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: room.occupancyRatio,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                  color: color,
                  backgroundColor: const Color(0xFFE2E8F0),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                availableSeats == null
                    ? 'Capacity: ${room.capacity} seats'
                    : '$availableSeats seats available',
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: room.amenities.map((amenity) {
                  return Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(amenity, style: const TextStyle(fontSize: 12)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.access_time,
                    size: 15,
                    color: Color(0xFF64748B),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      lastUpdated,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
