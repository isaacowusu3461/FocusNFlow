import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/study_session.dart';
import '../../providers/auth_provider.dart';
import '../../providers/session_provider.dart';
import '../../services/session_service.dart';
import '../sessions/group_sessions_screen.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _displayedMonth;
  late DateTime _selectedDate;

  bool _acceptedOnly = false;

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();

    _displayedMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  bool _sameDay(DateTime first, DateTime second) {
    final a = first.toLocal();
    final b = second.toLocal();

    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _changeMonth(int amount) {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + amount,
      );

      _selectedDate = _displayedMonth;
    });
  }

  void _goToToday() {
    final now = DateTime.now();

    setState(() {
      _displayedMonth = DateTime(now.year, now.month);
      _selectedDate = DateTime(now.year, now.month, now.day);
    });
  }

  List<StudySession> _sessionsForDay(
    List<StudySession> sessions,
    DateTime day,
  ) {
    return sessions.where((session) {
      return _sameDay(session.startAt, day);
    }).toList();
  }

  Color _statusColor(StudySession session, String userId) {
    if (session.isCancelled) {
      return Colors.red.shade700;
    }

    switch (session.responseFor(userId)) {
      case 'accepted':
        return Colors.green.shade700;

      case 'declined':
        return Colors.red.shade700;

      default:
        return Colors.orange.shade800;
    }
  }

  String _statusLabel(StudySession session, String userId) {
    if (session.isCancelled) return 'Cancelled';

    switch (session.responseFor(userId)) {
      case 'accepted':
        return 'Accepted';

      case 'declined':
        return 'Declined';

      default:
        return 'Pending Response';
    }
  }

  Widget _buildCalendar(List<StudySession> sessions) {
    final localizations = MaterialLocalizations.of(context);

    final firstDay = DateTime(_displayedMonth.year, _displayedMonth.month);

    final daysInMonth = DateTime(
      _displayedMonth.year,
      _displayedMonth.month + 1,
      0,
    ).day;

    final offset = firstDay.weekday - 1;

    final totalCells = ((offset + daysInMonth + 6) ~/ 7) * 7;

    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: () => _changeMonth(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    localizations.formatMonthYear(_displayedMonth),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: () => _changeMonth(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: weekdays.map((day) {
                return Expanded(
                  child: Text(
                    day,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                childAspectRatio: 0.85,
                crossAxisSpacing: 3,
                mainAxisSpacing: 3,
              ),
              itemCount: totalCells,
              itemBuilder: (context, index) {
                final dayNumber = index - offset + 1;

                if (dayNumber < 1 || dayNumber > daysInMonth) {
                  return const SizedBox.shrink();
                }

                final date = DateTime(
                  _displayedMonth.year,
                  _displayedMonth.month,
                  dayNumber,
                );

                final selected = _sameDay(date, _selectedDate);
                final isToday = _sameDay(date, DateTime.now());

                final daySessions = _sessionsForDay(sessions, date);

                final color = selected ? Colors.white : const Color(0xFF1E293B);

                return Semantics(
                  button: true,
                  selected: selected,
                  label:
                      '${localizations.formatFullDate(date)}, '
                      '${daySessions.length} sessions',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      setState(() {
                        _selectedDate = date;
                      });
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFF2563EB)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: isToday && !selected
                            ? Border.all(color: const Color(0xFF2563EB))
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$dayNumber',
                            style: TextStyle(
                              color: color,
                              fontWeight: selected || isToday
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          if (daySessions.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: selected
                                    ? Colors.white
                                    : const Color(0xFF2563EB),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionTile(StudySession session, String userId) {
    final start = TimeOfDay.fromDateTime(session.startAt.toLocal())
        .format(context);

    final end = TimeOfDay.fromDateTime(session.endAt.toLocal()).format(context);

    final statusColor = _statusColor(session, userId);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 5,
          height: 70,
          decoration: BoxDecoration(
            color: statusColor,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        title: Text(
          session.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$start – $end'),
              const SizedBox(height: 4),
              Text(session.location),
              const SizedBox(height: 4),
              Text(
                _statusLabel(session, userId),
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => GroupSessionsScreen(groupId: session.groupId),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummary(List<StudySession> sessions, String userId) {
    final upcoming = sessions.where((session) {
      return !session.isCancelled && session.endAt.isAfter(DateTime.now());
    }).toList();

    final accepted = upcoming.where((session) {
      return session.responseFor(userId) == 'accepted';
    }).length;

    final pending = upcoming.where((session) {
      return session.responseFor(userId) == 'pending';
    }).length;

    return Row(
      children: [
        Expanded(
          child: _summaryCard(
            'Upcoming',
            upcoming.length,
            const Color(0xFF2563EB),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _summaryCard('Accepted', accepted, Colors.green.shade700),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _summaryCard('Pending', pending, Colors.orange.shade800),
        ),
      ],
    );
  }

  Widget _summaryCard(String label, int count, Color color) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                color: color,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).asData?.value;

    if (user == null) {
      return const Center(child: Text('Please sign in.'));
    }

    final state = ref.watch(calendarSessionsProvider);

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
              const Icon(Icons.event_busy, size: 48),
              const SizedBox(height: 12),
              Text(
                SessionService.errorMessage(error),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  ref.invalidate(calendarSessionsProvider);
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (sessions) {
        final filtered = sessions.where((session) {
          if (!_acceptedOnly) return true;

          return !session.isCancelled &&
              session.responseFor(user.uid) == 'accepted';
        }).toList();

        final selectedSessions = _sessionsForDay(filtered, _selectedDate);

        return ListView(
          key: const PageStorageKey('calendar_scroll'),
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Your Study Schedule',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('Manage meetings across your study groups.'),
            const SizedBox(height: 16),
            _buildSummary(sessions, user.uid),
            const SizedBox(height: 16),
            _buildCalendar(filtered),
            Row(
              children: [
                TextButton.icon(
                  onPressed: _goToToday,
                  icon: const Icon(Icons.today),
                  label: const Text('Today'),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () {
                    ref.invalidate(calendarSessionsProvider);
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh'),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Accepted Sessions Only'),
              value: _acceptedOnly,
              onChanged: (value) {
                setState(() {
                  _acceptedOnly = value;
                });
              },
            ),
            const SizedBox(height: 16),
            Text(
              MaterialLocalizations.of(context).formatFullDate(_selectedDate),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (selectedSessions.isEmpty)
              const Card(
                elevation: 0,
                child: Padding(
                  padding: EdgeInsets.all(28),
                  child: Column(
                    children: [
                      Icon(
                        Icons.event_available_outlined,
                        size: 48,
                        color: Color(0xFF64748B),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'No Sessions Scheduled',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'There are no matching study '
                        'sessions for this date.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ...selectedSessions.map(
              (session) => _buildSessionTile(session, user.uid),
            ),
          ],
        );
      },
    );
  }
}
