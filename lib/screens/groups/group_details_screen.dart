import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/study_group.dart';
import '../chat/group_chat_screen.dart';
import '../sessions/group_sessions_screen.dart';
import '../timer/shared_focus_timer_screen.dart';
import '../resources/study_resources_screen.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../services/group_service.dart';

class GroupDetailsScreen extends ConsumerStatefulWidget {
  final String groupId;

  const GroupDetailsScreen({super.key, required this.groupId});

  @override
  ConsumerState<GroupDetailsScreen> createState() => _GroupDetailsScreenState();
}

class _GroupDetailsScreenState extends ConsumerState<GroupDetailsScreen> {
  bool _isBusy = false;

  Future<void> _performAction(
    Future<void> Function() action,
    String successMessage,
  ) async {
    if (_isBusy) return;

    setState(() {
      _isBusy = true;
    });

    try {
      await action();

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(successMessage)));
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(GroupService.errorMessage(error))));
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String buttonText,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: Text(buttonText),
            ),
          ],
        );
      },
    );

    return result == true;
  }

  Future<void> _joinGroup() async {
    final service = ref.read(groupServiceProvider);

    await _performAction(
      () => service.joinGroup(widget.groupId),
      'You joined the study group.',
    );
  }

  Future<void> _leaveGroup() async {
    final confirmed = await _confirm(
      title: 'Leave Group',
      message:
          'Are you sure you want to leave '
          'this study group?',
      buttonText: 'Leave',
    );

    if (!mounted || !confirmed) return;

    final service = ref.read(groupServiceProvider);

    await _performAction(
      () => service.leaveGroup(widget.groupId),
      'You left the study group.',
    );
  }

  Future<void> _removeMember(String memberId, String memberName) async {
    final confirmed = await _confirm(
      title: 'Remove Member',
      message: 'Remove $memberName from this group?',
      buttonText: 'Remove',
    );

    if (!mounted || !confirmed) return;

    final service = ref.read(groupServiceProvider);

    await _performAction(
      () => service.removeMember(groupId: widget.groupId, memberId: memberId),
      'Member removed successfully.',
    );
  }

  Widget _buildMembers(StudyGroup group, String userId) {
    final isOwner = group.isOwner(userId);

    final memberIds = [
      group.ownerId,
      ...group.memberIds.where((id) => id != group.ownerId),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Members (${group.memberCount})',
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...memberIds.map((memberId) {
          final name = group.memberNames[memberId] ?? 'Student';

          final memberIsOwner = memberId == group.ownerId;

          final isCurrentUser = memberId == userId;

          return Card(
            elevation: 0,
            child: ListTile(
              leading: CircleAvatar(
                child: Text(
                  name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                ),
              ),
              title: Text(isCurrentUser ? '$name (You)' : name),
              subtitle: Text(memberIsOwner ? 'Group Owner' : 'Member'),
              trailing: memberIsOwner
                  ? const Icon(
                      Icons.verified_user_outlined,
                      color: Color(0xFF2563EB),
                    )
                  : isOwner
                  ? IconButton(
                      tooltip: 'Remove $name',
                      onPressed: _isBusy
                          ? null
                          : () => _removeMember(memberId, name),
                      icon: const Icon(
                        Icons.person_remove_outlined,
                        color: Colors.red,
                      ),
                    )
                  : null,
            ),
          );
        }),
      ],
    );
  }

  Widget _buildDetails(StudyGroup group, String userId) {
    final isMember = group.isMember(userId);
    final isOwner = group.isOwner(userId);

    final profile = ref.watch(userProfileProvider).asData?.value;

    final hasCourse =
        profile?.courses
            .map(GroupService.normalizeCourse)
            .contains(group.courseCode) ??
        false;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.groups, color: Colors.white, size: 44),
                const SizedBox(height: 16),
                Text(
                  group.name,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  group.courseCode,
                  style: const TextStyle(
                    color: Color(0xFFE0E7FF),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Created by ${group.ownerName}',
                  style: const TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'About This Group',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(group.description),
          const SizedBox(height: 24),
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.people_outline),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${group.memberCount} / '
                          '${group.maxMembers} members',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(
                        group.isFull ? 'Full' : '${group.availableSlots} open',
                        style: TextStyle(
                          color: group.isFull
                              ? Colors.red
                              : Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: group.membershipRatio,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (_isBusy)
            const Center(child: CircularProgressIndicator())
          else if (isOwner)
            const ListTile(
              leading: Icon(Icons.admin_panel_settings),
              title: Text('You own this group'),
              subtitle: Text('You can manage group membership.'),
            )
          else if (isMember)
            OutlinedButton.icon(
              onPressed: _leaveGroup,
              icon: const Icon(Icons.exit_to_app),
              label: const Text('Leave Group'),
            )
          else
            FilledButton.icon(
              onPressed: group.canJoin(userId) && hasCourse ? _joinGroup : null,
              icon: const Icon(Icons.group_add),
              label: Text(
                group.isFull
                    ? 'Group Full'
                    : !hasCourse
                    ? 'Add Course to Profile First'
                    : 'Join Group',
              ),
            ),

          const SizedBox(height: 24),

          if (isMember)
            _buildMembers(group, userId)
          else
            const Card(
              elevation: 0,
              child: ListTile(
                leading: Icon(Icons.lock_outline),
                title: Text('Group Collaboration'),
                subtitle: Text(
                  'Join this group to access its '
                  'collaboration features.',
                ),
              ),
            ),

          if (isMember) ...[
            const SizedBox(height: 20),
            Card(
              elevation: 0,
              child: ListTile(
                leading: const Icon(Icons.chat_bubble_outline),
                title: const Text('Group Chat'),
                subtitle: const Text(
                  'Send messages and collaborate '
                  'with your study group.',
                ),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GroupChatScreen(groupId: group.id),
                    ),
                  );
                },
              ),
            ),

            // Members can propose and coordinate study sessions.
            Card(
              elevation: 0,
              child: ListTile(
                leading: const Icon(Icons.event_available_outlined),
                title: const Text('Study Sessions'),
                subtitle: const Text(
                  'Propose meetings, respond to invitations '
                  'and coordinate your study schedule.',
                ),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GroupSessionsScreen(groupId: group.id),
                    ),
                  );
                },
              ),
            ),

            // Current members can join a synchronized focus session.
            Card(
              elevation: 0,
              child: ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: const Text('Shared Focus Timer'),
                subtitle: const Text(
                  'Start or join a synchronized focus session.',
                ),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SharedFocusTimerScreen(groupId: group.id),
                    ),
                  );
                },
              ),
            ),

            // Current group members can share academic resources.
            Card(
              elevation: 0,
              child: ListTile(
                leading: const Icon(Icons.folder_shared_outlined),
                title: const Text('Study Resources'),
                subtitle: const Text(
                  'Upload, download and share study materials.',
                ),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => StudyResourcesScreen(groupId: group.id),
                    ),
                  );
                },
              ),
            ),
          ],

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groupState = ref.watch(studyGroupProvider(widget.groupId));

    final user = ref.watch(authStateProvider).asData?.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Group Details')),
      body: user == null
          ? const Center(child: Text('Please sign in.'))
          : groupState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        GroupService.errorMessage(error),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () {
                          ref.invalidate(studyGroupProvider(widget.groupId));
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (group) {
                if (group == null) {
                  return const Center(
                    child: Text('This group is no longer available.'),
                  );
                }

                return _buildDetails(group, user.uid);
              },
            ),
    );
  }
}
