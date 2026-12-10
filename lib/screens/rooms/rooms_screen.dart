import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/study_room.dart';
import '../../providers/room_provider.dart';
import '../../services/room_service.dart';
import '../../widgets/room_card.dart';

class RoomsScreen extends ConsumerStatefulWidget {
  const RoomsScreen({super.key});

  @override
  ConsumerState<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends ConsumerState<RoomsScreen> {
  final _searchController = TextEditingController();

  String _search = '';
  int _minimumCapacity = 0;

  final Set<String> _selectedAmenities = {};

  bool _availableOnly = false;
  bool _showMap = false;

  static const _amenities = [
    'Wi-Fi',
    'Whiteboard',
    'Power Outlets',
    'Monitor',
    'Quiet Space',
    'Accessible',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _search = '';
      _minimumCapacity = 0;
      _selectedAmenities.clear();
      _availableOnly = false;
    });
  }

  void _showRoomDetails(StudyRoom room, DateTime now) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Room Details',
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                RoomCard(room: room, now: now),
                const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('Demonstration data'),
                  subtitle: Text(
                    'Room locations and occupancy values '
                    'are simulated for this project.',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _summaryItem(String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                color: color,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary(List<StudyRoom> rooms, DateTime now) {
    final available = rooms.where((room) {
      return room.statusAt(now) == RoomStatus.available;
    }).length;

    final nearlyFull = rooms.where((room) {
      return room.statusAt(now) == RoomStatus.nearlyFull;
    }).length;

    final full = rooms.where((room) {
      return room.statusAt(now) == RoomStatus.full;
    }).length;

    return Row(
      children: [
        _summaryItem('Available', available, const Color(0xFF15803D)),
        const SizedBox(width: 8),
        _summaryItem('Nearly Full', nearlyFull, const Color(0xFFB45309)),
        const SizedBox(width: 8),
        _summaryItem('Full', full, const Color(0xFFDC2626)),
      ],
    );
  }

  Widget _buildMap(List<StudyRoom> rooms, DateTime now) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Campus Room Map',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        const Text(
          'Illustrative campus layout — not to scale. '
          'Select a marker to view room details.',
        ),
        const SizedBox(height: 16),
        Container(
          height: 340,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFCBD5E1)),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  Positioned(
                    left: constraints.maxWidth * 0.46,
                    top: 0,
                    bottom: 0,
                    child: Container(width: 22, color: Colors.white),
                  ),
                  Positioned(
                    top: 150,
                    left: 0,
                    right: 0,
                    child: Container(height: 22, color: Colors.white),
                  ),
                  for (final room in rooms)
                    Positioned(
                      left:
                          room.mapX.clamp(0.0, 1.0).toDouble() *
                          (constraints.maxWidth - 48),
                      top:
                          room.mapY.clamp(0.0, 1.0).toDouble() *
                          (constraints.maxHeight - 48),
                      child: Tooltip(
                        message: room.name,
                        child: Material(
                          color: RoomCard.statusColor(room.statusAt(now)),
                          shape: const CircleBorder(),
                          elevation: 2,
                          child: IconButton(
                            tooltip: 'View ${room.name}',
                            onPressed: () {
                              _showRoomDetails(room, now);
                            },
                            icon: const Icon(
                              Icons.location_on,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: RoomStatus.values.map((status) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.circle,
                  size: 12,
                  color: RoomCard.statusColor(status),
                ),
                const SizedBox(width: 5),
                Text(
                  RoomCard.statusText(status),
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        ...rooms.map((room) {
          return ListTile(
            leading: Icon(
              Icons.location_on,
              color: RoomCard.statusColor(room.statusAt(now)),
            ),
            title: Text(room.name),
            subtitle: Text(room.building),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showRoomDetails(room, now),
          );
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final roomsState = ref.watch(studyRoomsProvider);

    final now = ref.watch(roomClockProvider).asData?.value ?? DateTime.now();

    return roomsState.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 56),
              const SizedBox(height: 16),
              const Text(
                'Unable to load study rooms.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  ref.invalidate(studyRoomsProvider);
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (rooms) {
        final filteredRooms = RoomService.filterRooms(
          rooms,
          search: _search,
          minimumCapacity: _minimumCapacity,
          amenities: _selectedAmenities,
          availableOnly: _availableOnly,
          now: now,
        );

        return SingleChildScrollView(
          key: const PageStorageKey('rooms_scroll'),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Find a Study Space',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text('Discover study rooms and check occupancy.'),
              const SizedBox(height: 12),
              const Card(
                elevation: 0,
                child: ListTile(
                  leading: Icon(Icons.science_outlined),
                  title: Text('Simulated Campus Data'),
                  subtitle: Text(
                    'Updates are synchronized through Firestore. '
                    'This is not an official campus occupancy feed.',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildSummary(rooms, now),
              const SizedBox(height: 20),
              TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _search = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search rooms or buildings',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();

                            setState(() {
                              _search = '';
                            });
                          },
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Filters',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _clearFilters,
                    child: const Text('Clear All'),
                  ),
                ],
              ),
              DropdownButtonFormField<int>(
                initialValue: _minimumCapacity,
                decoration: const InputDecoration(
                  labelText: 'Minimum Room Capacity',
                ),
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Any capacity')),
                  DropdownMenuItem(value: 4, child: Text('4+ seats')),
                  DropdownMenuItem(value: 8, child: Text('8+ seats')),
                  DropdownMenuItem(value: 12, child: Text('12+ seats')),
                  DropdownMenuItem(value: 20, child: Text('20+ seats')),
                ],
                onChanged: (value) {
                  setState(() {
                    _minimumCapacity = value ?? 0;
                  });
                },
              ),
              const SizedBox(height: 16),
              const Text(
                'Amenities',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _amenities.map((amenity) {
                  return FilterChip(
                    label: Text(amenity),
                    selected: _selectedAmenities.contains(amenity),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedAmenities.add(amenity);
                        } else {
                          _selectedAmenities.remove(amenity);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Available Rooms Only'),
                subtitle: const Text(
                  'Exclude full, closed and uncertain rooms',
                ),
                value: _availableOnly,
                onChanged: (value) {
                  setState(() {
                    _availableOnly = value;
                  });
                },
              ),
              const SizedBox(height: 12),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.list),
                    label: Text('List'),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.map_outlined),
                    label: Text('Map'),
                  ),
                ],
                selected: {_showMap},
                onSelectionChanged: (selection) {
                  setState(() {
                    _showMap = selection.first;
                  });
                },
              ),
              const SizedBox(height: 20),
              Text(
                '${filteredRooms.length} rooms found',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              if (filteredRooms.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Icon(Icons.search_off, size: 56),
                        const SizedBox(height: 12),
                        const Text(
                          'No matching study rooms',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Try changing your search or filters.',
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: _clearFilters,
                          child: const Text('Reset Filters'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (_showMap)
                _buildMap(filteredRooms, now)
              else
                ...filteredRooms.map((room) {
                  return RoomCard(
                    room: room,
                    now: now,
                    onTap: () => _showRoomDetails(room, now),
                  );
                }),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}
