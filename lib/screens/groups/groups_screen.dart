
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_user.dart';
import '../../models/study_group.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../services/group_service.dart';
import 'create_group_screen.dart';
import 'group_details_screen.dart';

class GroupsScreen extends ConsumerStatefulWidget {
  const GroupsScreen({super.key});

  @override
  ConsumerState<GroupsScreen> createState() =>
      _GroupsScreenState();
}

class _GroupsScreenState
    extends ConsumerState<GroupsScreen> {
  final _searchController = TextEditingController();

  String _search = '';
  String _selectedCourse = '';

  bool _myGroupsOnly = false;
  bool _availableOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _search = '';
      _selectedCourse = '';
      _availableOnly = false;
    });
  }

  void _openGroup(String groupId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GroupDetailsScreen(
          groupId: groupId,
        ),
      ),
    );
  }

  Future<void> _createGroup(AppUser user) async {
    if (user.courses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Add a course to your profile first.',
          ),
        ),
      );

      return;
    }

    final groupId = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => CreateGroupScreen(user: user),
      ),
    );

    if (!mounted || groupId == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Study group created successfully'),
      ),
    );

    _openGroup(groupId);
  }

  Widget _groupCard(
    StudyGroup group,
    String userId,
  ) {
    final isMember = group.isMember(userId);
    final isOwner = group.isOwner(userId);

    final status = isOwner
        ? 'Owner'
        : isMember
            ? 'Joined'
            : group.isFull
                ? 'Full'
                : 'Open';

    final color = isMember
        ? const Color(0xFF2563EB)
        : group.isFull
            ? const Color(0xFFDC2626)
            : const Color(0xFF15803D);

    return Card(
      elevation: 0,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(
          color: Color(0xFFE2E8F0),
        ),
      ),
      child: InkWell(
        onTap: () => _openGroup(group.id),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE9FE),
                      borderRadius:
                          BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.groups_outlined,
                      color: Color(0xFF7C3AED),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          group.courseCode,
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.10),
                      borderRadius:
                          BorderRadius.circular(20),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                group.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 14),
              Text(
                'Created by ${group.ownerName}',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.people_outline,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${group.memberCount} / '
                      '${group.maxMembers} members',
                    ),
                  ),
                  Text(
                    '${group.availableSlots} open',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: group.membershipRatio,
                minHeight: 7,
                borderRadius: BorderRadius.circular(8),
                color: color,
                backgroundColor: const Color(0xFFE2E8F0),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _openGroup(group.id),
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('View Group'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(userProfileProvider);
    final groupsState = ref.watch(studyGroupsProvider);

    final user = profileState.asData?.value;

    if (user == null) {
      return const Center(
        child: Text(
          'Complete your profile to access study groups.',
        ),
      );
    }

    return groupsState.when(
      loading: () => const Center(
        child: CircularProgressIndicator(),
      ),
      error: (error, stackTrace) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                GroupService.errorMessage(error),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  ref.invalidate(studyGroupsProvider);
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (groups) {
        final courses = {
          ...user.courses,
          ...groups.map((group) => group.courseCode),
        }.toList()
          ..sort();

        final selectedCourse =
            courses.contains(_selectedCourse)
                ? _selectedCourse
                : '';

        final filteredGroups = GroupService.filterGroups(
          groups,
          userId: user.uid,
          search: _search,
          courseCode: selectedCourse,
          myGroupsOnly: _myGroupsOnly,
          availableOnly: _availableOnly,
        );

        final joinedCount = groups.where((group) {
          return group.isMember(user.uid);
        }).length;

        return SingleChildScrollView(
          key: const PageStorageKey('groups_scroll'),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Find Your Study Community',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Connect with classmates and '
                'work toward shared academic goals.',
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => _createGroup(user),
                icon: const Icon(Icons.group_add),
                label: const Text('Create Study Group'),
              ),
              const SizedBox(height: 20),
              SegmentedButton<bool>(
                segments: [
                  const ButtonSegment(
                    value: false,
                    icon: Icon(Icons.explore_outlined),
                    label: Text('Discover'),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: const Icon(Icons.groups_outlined),
                    label: Text('My Groups ($joinedCount)'),
                  ),
                ],
                selected: {_myGroupsOnly},
                onSelectionChanged: (selection) {
                  setState(() {
                    _myGroupsOnly = selection.first;

                    if (_myGroupsOnly) {
                      _availableOnly = false;
                    }
                  });
                },
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _search = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search study groups',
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
              DropdownButtonFormField<String>(
                key: ValueKey(selectedCourse),
                initialValue: selectedCourse,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Filter by Course',
                ),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('All Courses'),
                  ),
                  ...courses.map((course) {
                    return DropdownMenuItem(
                      value: course,
                      child: Text(course),
                    );
                  }),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedCourse = value ?? '';
                  });
                },
              ),
              if (!_myGroupsOnly)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Available Groups Only',
                  ),
                  subtitle: const Text(
                    'Groups with open membership slots',
                  ),
                  value: _availableOnly,
                  onChanged: (value) {
                    setState(() {
                      _availableOnly = value;
                    });
                  },
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${filteredGroups.length} groups found',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _clearFilters,
                    child: const Text('Clear Filters'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (filteredGroups.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.groups_outlined,
                        size: 60,
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _myGroupsOnly
                            ? 'No matching joined groups'
                            : 'No study groups found',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Try changing your filters '
                        'or create a new study group.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                ...filteredGroups.map((group) {
                  return _groupCard(group, user.uid);
                }),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}
