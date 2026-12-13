import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/study_assignment.dart';
import '../../providers/assignment_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/assignment_service.dart';
import 'assignment_form_screen.dart';

class AssignmentsScreen extends ConsumerStatefulWidget {
  const AssignmentsScreen({super.key});

  @override
  ConsumerState<AssignmentsScreen> createState() => _AssignmentsScreenState();
}

class _AssignmentsScreenState extends ConsumerState<AssignmentsScreen> {
  final _searchController = TextEditingController();
  final Set<String> _busyAssignments = {};

  String _search = '';
  String? _course;
  AssignmentStatus? _status;
  AssignmentDifficulty? _difficulty;
  bool _overdueOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openForm([StudyAssignment? assignment]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AssignmentFormScreen(assignment: assignment),
      ),
    );

    if (saved == true && mounted) {
      _showMessage(
        assignment == null
            ? 'Assignment created successfully.'
            : 'Assignment updated successfully.',
      );
    }
  }

  Future<void> _toggleCompleted(StudyAssignment assignment) async {
    if (_busyAssignments.contains(assignment.id)) {
      return;
    }

    setState(() => _busyAssignments.add(assignment.id));

    try {
      await ref
          .read(assignmentServiceProvider)
          .setCompleted(assignment.id, !assignment.isCompleted);

      if (mounted) {
        _showMessage(
          assignment.isCompleted
              ? 'Assignment marked as pending.'
              : 'Assignment marked as completed.',
        );
      }
    } catch (error) {
      if (mounted) {
        _showMessage(AssignmentService.errorMessage(error));
      }
    } finally {
      if (mounted) {
        setState(() => _busyAssignments.remove(assignment.id));
      }
    }
  }

  Future<void> _deleteAssignment(StudyAssignment assignment) async {
    final uid = ref.read(authStateProvider).asData?.value?.uid;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Assignment'),
        content: Text('Are you sure you want to delete "${assignment.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true ||
        !mounted ||
        uid == null ||
        ref.read(authStateProvider).asData?.value?.uid != uid ||
        _busyAssignments.contains(assignment.id)) {
      return;
    }

    setState(() => _busyAssignments.add(assignment.id));

    try {
      await ref.read(assignmentServiceProvider).deleteAssignment(assignment.id);

      if (mounted) {
        _showMessage('Assignment deleted successfully.');
      }
    } catch (error) {
      if (mounted) {
        _showMessage(AssignmentService.errorMessage(error));
      }
    } finally {
      if (mounted) {
        setState(() => _busyAssignments.remove(assignment.id));
      }
    }
  }

  void _clearFilters() {
    _searchController.clear();

    setState(() {
      _search = '';
      _course = null;
      _status = null;
      _difficulty = null;
      _overdueOnly = false;
    });
  }

  Widget _summaryCard(List<StudyAssignment> assignments) {
    final pending = assignments.where((item) => !item.isCompleted).toList();

    final completed = assignments.length - pending.length;

    final overdue = pending
        .where((item) => item.isOverdueAt(DateTime.now()))
        .length;

    final minutes = pending.fold<int>(
      0,
      (total, item) => total + item.estimatedMinutes,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Study Workload',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _summaryItem('Pending', pending.length),
                _summaryItem('Completed', completed),
                _summaryItem('Overdue', overdue),
              ],
            ),
            const Divider(height: 32),
            Row(
              children: [
                const Icon(Icons.schedule),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${minutes ~/ 60}h ${minutes % 60}m '
                    'remaining study time',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryItem(String label, int count) {
    return Expanded(
      child: Column(
        children: [
          Text('$count', style: Theme.of(context).textTheme.headlineSmall),
          Text(label),
        ],
      ),
    );
  }

  Widget _assignmentCard(StudyAssignment assignment) {
    final overdue = assignment.isOverdueAt(DateTime.now());
    final busy = _busyAssignments.contains(assignment.id);

    final deadline = MaterialLocalizations.of(context)
        .formatMediumDate(assignment.deadline.toLocal());

    final deadlineTime = TimeOfDay.fromDateTime(assignment.deadline.toLocal())
        .format(context);

    return Card(
      key: ValueKey('assignment_${assignment.id}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: assignment.isCompleted,
                  onChanged: busy ? null : (_) => _toggleCompleted(assignment),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      assignment.title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        decoration: assignment.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  enabled: !busy,
                  onSelected: (value) {
                    if (value == 'edit') {
                      _openForm(assignment);
                    } else if (value == 'delete') {
                      _deleteAssignment(assignment);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            if (assignment.description.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(assignment.description),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                Chip(label: Text(assignment.courseCode)),
                Chip(label: Text(assignment.difficultyLabel)),
                Chip(label: Text(assignment.formattedDuration)),
                Chip(
                  label: Text(overdue ? 'Overdue' : assignment.statusLabel),
                  backgroundColor: overdue
                      ? Theme.of(context).colorScheme.errorContainer
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.event_outlined, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text('Due $deadline at $deadlineTime')),
              ],
            ),
            if (assignment.prerequisiteIds.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${assignment.prerequisiteIds.length} '
                'prerequisite assignment(s)',
              ),
            ],
            if (busy) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAssignments(List<StudyAssignment> assignments) {
    final courses = assignments.map((item) => item.courseCode).toSet().toList()
      ..sort();

    final filtered = AssignmentService.filterAssignments(
      assignments,
      search: _search,
      courseCode: _course,
      status: _status,
      difficulty: _difficulty,
      overdueOnly: _overdueOnly,
    );

    return RefreshIndicator(
      onRefresh: () async {
        try {
          await ref.read(assignmentServiceProvider).getAssignments();
          ref.invalidate(assignmentsProvider);
        } catch (error) {
          if (mounted) {
            _showMessage(AssignmentService.errorMessage(error));
          }
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          _summaryCard(assignments),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              labelText: 'Search Assignments',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) {
              setState(() => _search = value);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('course_$_course'),
            initialValue: courses.contains(_course) ? _course : '',
            decoration: const InputDecoration(labelText: 'Filter by Course'),
            items: [
              const DropdownMenuItem(value: '', child: Text('All Courses')),
              ...courses.map(
                (course) =>
                    DropdownMenuItem(value: course, child: Text(course)),
              ),
            ],
            onChanged: (value) {
              setState(() {
                _course = value == '' ? null : value;
              });
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('status_$_status'),
            initialValue: _status?.name ?? '',
            decoration: const InputDecoration(labelText: 'Filter by Status'),
            items: const [
              DropdownMenuItem(value: '', child: Text('All Statuses')),
              DropdownMenuItem(value: 'pending', child: Text('Pending')),
              DropdownMenuItem(value: 'completed', child: Text('Completed')),
            ],
            onChanged: (value) {
              setState(() {
                _status = value == null || value.isEmpty
                    ? null
                    : AssignmentStatus.values.byName(value);
              });
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('difficulty_$_difficulty'),
            initialValue: _difficulty?.name ?? '',
            decoration: const InputDecoration(
              labelText: 'Filter by Difficulty',
            ),
            items: const [
              DropdownMenuItem(value: '', child: Text('All Difficulties')),
              DropdownMenuItem(value: 'easy', child: Text('Easy')),
              DropdownMenuItem(value: 'medium', child: Text('Medium')),
              DropdownMenuItem(value: 'hard', child: Text('Hard')),
            ],
            onChanged: (value) {
              setState(() {
                _difficulty = value == null || value.isEmpty
                    ? null
                    : AssignmentDifficulty.values.byName(value);
              });
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Overdue Assignments Only'),
            value: _overdueOnly,
            onChanged: (value) {
              setState(() => _overdueOnly = value);
            },
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _clearFilters,
              child: const Text('Clear Filters'),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${filtered.length} assignment(s)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  const Icon(Icons.assignment_outlined, size: 56),
                  const SizedBox(height: 16),
                  Text(
                    assignments.isEmpty
                        ? 'No assignments yet.'
                        : 'No assignments match your filters.',
                  ),
                  if (assignments.isEmpty)
                    TextButton(
                      onPressed: () => _openForm(),
                      child: const Text('Create Your First Assignment'),
                    ),
                ],
              ),
            ),
          ...filtered.map(_assignmentCard),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final assignments = ref.watch(assignmentsProvider);
    final user = ref.watch(authStateProvider).asData?.value;

    if (user == null) {
      return const Center(child: Text('Sign in to manage your assignments.'));
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_assignment',
        key: const Key('add_assignment_button'),
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Assignment'),
      ),
      body: assignments.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48),
                const SizedBox(height: 12),
                Text(AssignmentService.errorMessage(error)),
                TextButton(
                  onPressed: () {
                    ref.invalidate(assignmentsProvider);
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: _buildAssignments,
      ),
    );
  }
}
