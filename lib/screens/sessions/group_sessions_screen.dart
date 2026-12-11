import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/study_group.dart';
import '../../models/study_session.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../providers/session_provider.dart';
import '../../services/session_service.dart';
import 'session_form_screen.dart';

class GroupSessionsScreen extends ConsumerStatefulWidget {
  final String groupId;

  const GroupSessionsScreen({super.key, required this.groupId});

  @override
  ConsumerState<GroupSessionsScreen> createState() =>
      _GroupSessionsScreenState();
}

class _GroupSessionsScreenState extends ConsumerState<GroupSessionsScreen> {
  bool _isBusy = false;
  bool _showPastSessions = false;

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String buttonText,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: Text(buttonText),
            ),
          ],
        );
      },
    );

    return result == true;
  }

  Future<void> _openForm({StudySession? session}) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            SessionFormScreen(groupId: widget.groupId, session: session),
      ),
    );

    if (!mounted || result != true) return;

    _showMessage(
      session == null
          ? 'Study session proposed successfully.'
          : 'Study session revised successfully.',
    );
  }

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
      _showMessage(successMessage);
    } catch (error) {
      _showMessage(SessionService.errorMessage(error));
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  Future<void> _respond(StudySession session, String response) async {
    if (_isBusy) return;

    if (response == 'accepted') {
      final profile = ref.read(userProfileProvider).asData?.value;

      final fitsAvailability = SessionService.fitsAvailability(
        startAt: session.startAt,
        endAt: session.endAt,
        preferences: profile?.preferences ?? {},
      );

      if (!fitsAvailability) {
        final confirmed = await _confirm(
          title: 'Availability Warning',
          message:
              'This session falls outside your saved '
              'study availability. Accept anyway?',
          buttonText: 'Accept',
        );

        if (!mounted || !confirmed) return;
      }
    }

    final service = ref.read(sessionServiceProvider);

    await _performAction(
      () => service.respond(session: session, response: response),
      response == 'accepted' ? 'Session accepted.' : 'Session declined.',
    );
  }

  Future<void> _cancelSession(StudySession session) async {
    final confirmed = await _confirm(
      title: 'Cancel Session',
      message: 'Cancel "${session.title}" for all group members?',
      buttonText: 'Cancel Session',
    );

    if (!mounted || !confirmed) return;

    final service = ref.read(sessionServiceProvider);

    await _performAction(
      () => service.cancelSession(session),
      'Study session cancelled.',
    );
  }

  Color _responseColor(String response) {
    switch (response) {
      case 'accepted':
        return Colors.green.shade700;

      case 'declined':
        return Colors.red.shade700;

      default:
        return Colors.orange.shade800;
    }
  }

  String _responseLabel(String response) {
    switch (response) {
      case 'accepted':
        return 'Accepted';

      case 'declined':
        return 'Declined';

      default:
        return 'Pending';
    }
  }

  void _showResponses(StudySession session, StudyGroup group) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'Member Responses',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...group.memberIds.map((memberId) {
                final response = session.responseFor(memberId);

                return ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.person_outline),
                  ),
                  title: Text(group.memberNames[memberId] ?? 'Student'),
                  subtitle: Text(
                    session.organizerId == memberId
                        ? 'Session Organizer'
                        : 'Group Member',
                  ),
                  trailing: Text(
                    _responseLabel(response),
                    style: TextStyle(
                      color: _responseColor(response),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSessionCard(
    StudySession session,
    StudyGroup group,
    String userId,
  ) {
    final localizations = MaterialLocalizations.of(context);

    final isOrganizer = session.isOrganizer(userId);
    final isGroupOwner = group.isOwner(userId);

    final response = session.responseFor(userId);

    final canRespond =
        !session.isCancelled && session.startAt.isAfter(DateTime.now());

    final acceptedCount = group.memberIds
        .where((id) => session.responseFor(id) == 'accepted')
        .length;

    final declinedCount = group.memberIds
        .where((id) => session.responseFor(id) == 'declined')
        .length;

    final pendingCount = group.memberCount - acceptedCount - declinedCount;

    final date = localizations.formatFullDate(session.startAt.toLocal());

    final startTime = TimeOfDay.fromDateTime(session.startAt.toLocal())
        .format(context);

    final endTime = TimeOfDay.fromDateTime(session.endAt.toLocal())
        .format(context);

    final statusLabel = session.isCancelled
        ? 'Cancelled'
        : session.hasEnded
        ? 'Completed'
        : _responseLabel(response);

    final statusColor = session.isCancelled
        ? Colors.red.shade700
        : session.hasEnded
        ? Colors.grey.shade700
        : _responseColor(response);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    session.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Chip(
                  label: Text(
                    statusLabel,
                    style: TextStyle(color: statusColor, fontSize: 12),
                  ),
                  backgroundColor: statusColor.withValues(alpha: 0.08),
                ),
              ],
            ),
            if (session.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(session.description),
            ],
            const SizedBox(height: 16),
            _detailRow(Icons.calendar_today_outlined, date),
            _detailRow(Icons.schedule, '$startTime – $endTime'),
            _detailRow(Icons.location_on_outlined, session.location),
            _detailRow(
              Icons.person_outline,
              'Organized by ${session.organizerName}',
            ),
            _detailRow(Icons.history, 'Revision ${session.revision}'),
            const Divider(height: 28),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(
                  '$acceptedCount accepted',
                  style: TextStyle(color: Colors.green.shade700),
                ),
                Text(
                  '$pendingCount pending',
                  style: TextStyle(color: Colors.orange.shade800),
                ),
                Text(
                  '$declinedCount declined',
                  style: TextStyle(color: Colors.red.shade700),
                ),
              ],
            ),
            TextButton.icon(
              onPressed: () => _showResponses(session, group),
              icon: const Icon(Icons.people_outline),
              label: const Text('View Member Responses'),
            ),
            if (canRespond) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (!isOrganizer) ...[
                    FilledButton.icon(
                      onPressed: _isBusy || response == 'accepted'
                          ? null
                          : () => _respond(session, 'accepted'),
                      icon: const Icon(Icons.check),
                      label: const Text('Accept'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _isBusy || response == 'declined'
                          ? null
                          : () => _respond(session, 'declined'),
                      icon: const Icon(Icons.close),
                      label: const Text('Decline'),
                    ),
                  ],
                  if (isOrganizer)
                    OutlinedButton.icon(
                      onPressed: _isBusy
                          ? null
                          : () => _openForm(session: session),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Revise'),
                    ),
                  if (isOrganizer || isGroupOwner)
                    TextButton.icon(
                      onPressed: _isBusy ? null : () => _cancelSession(session),
                      icon: const Icon(Icons.event_busy),
                      label: const Text('Cancel Session'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.red.shade700,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 19, color: const Color(0xFF64748B)),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  Widget _buildSessions(StudyGroup group, String userId) {
    final state = ref.watch(groupSessionsProvider(widget.groupId));

    return state.when(
      skipLoadingOnReload: false,
      skipLoadingOnRefresh: false,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                SessionService.errorMessage(error),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  ref.invalidate(groupSessionsProvider(widget.groupId));
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (sessions) {
        final visibleSessions = sessions.where((session) {
          return _showPastSessions ||
              (!session.hasEnded && !session.isCancelled);
        }).toList();

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              group.name,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              '${group.courseCode} • '
              '${group.memberCount} members',
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _isBusy ? null : () => _openForm(),
              icon: const Icon(Icons.add),
              label: const Text('Propose Session'),
            ),
            if (_isBusy) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Show Past and Cancelled'),
              value: _showPastSessions,
              onChanged: (value) {
                setState(() {
                  _showPastSessions = value;
                });
              },
            ),
            const SizedBox(height: 12),
            if (visibleSessions.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    Icon(
                      Icons.event_note_outlined,
                      size: 64,
                      color: Color(0xFF64748B),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No Study Sessions',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Propose a session to start planning '
                      'with your study group.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ...visibleSessions.map(
              (session) => _buildSessionCard(session, group, userId),
            ),
          ],
        );
      },
    );
  }

  Widget _accessDenied() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline, size: 64),
            SizedBox(height: 16),
            Text(
              'Session Access Restricted',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Only current group members can '
              'access study sessions.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).asData?.value;

    final groupState = ref.watch(studyGroupProvider(widget.groupId));

    return Scaffold(
      appBar: AppBar(title: const Text('Study Sessions')),
      body: user == null
          ? _accessDenied()
          : groupState.when(
              skipLoadingOnReload: false,
              skipLoadingOnRefresh: false,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => _accessDenied(),
              data: (group) {
                if (group == null || !group.isMember(user.uid)) {
                  return _accessDenied();
                }

                return _buildSessions(group, user.uid);
              },
            ),
    );
  }
}
