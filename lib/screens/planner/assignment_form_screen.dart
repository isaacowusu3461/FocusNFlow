import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/study_assignment.dart';
import '../../providers/assignment_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/assignment_service.dart';

class AssignmentFormScreen extends ConsumerStatefulWidget {
  final StudyAssignment? assignment;

  const AssignmentFormScreen({super.key, this.assignment});

  @override
  ConsumerState<AssignmentFormScreen> createState() =>
      _AssignmentFormScreenState();
}

class _AssignmentFormScreenState extends ConsumerState<AssignmentFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _durationController;

  late DateTime _deadline;
  late AssignmentDifficulty _difficulty;

  String? _courseCode;
  final Set<String> _prerequisiteIds = {};

  bool _isSaving = false;

  bool get _isEditing => widget.assignment != null;

  @override
  void initState() {
    super.initState();

    final assignment = widget.assignment;

    _titleController = TextEditingController(text: assignment?.title ?? '');

    _descriptionController = TextEditingController(
      text: assignment?.description ?? '',
    );

    _durationController = TextEditingController(
      text: (assignment?.estimatedMinutes ?? 60).toString(),
    );

    _courseCode = assignment?.courseCode;

    _deadline =
        assignment?.deadline ?? DateTime.now().add(const Duration(days: 1));

    _difficulty = assignment?.difficulty ?? AssignmentDifficulty.medium;

    _prerequisiteIds.addAll(assignment?.prerequisiteIds ?? []);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();

    super.dispose();
  }

  Future<void> _selectDeadline() async {
    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);

    final lastDate = DateTime(now.year + 5, 12, 31);

    final initialDate = _deadline.isBefore(today) || _deadline.isAfter(lastDate)
        ? today
        : _deadline;

    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: lastDate,
    );

    if (date == null || !mounted) {
      return;
    }

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_deadline),
    );

    if (time == null || !mounted) {
      return;
    }

    setState(() {
      _deadline = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) {
      return;
    }

    if (_courseCode == null) {
      _showMessage('Please select a course.');
      return;
    }

    final assignment = StudyAssignment(
      id: widget.assignment?.id ?? '',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      courseCode: _courseCode!,
      deadline: _deadline,
      estimatedMinutes: int.parse(_durationController.text.trim()),
      difficulty: _difficulty,
      status: widget.assignment?.status ?? AssignmentStatus.pending,
      prerequisiteIds: _prerequisiteIds.toList()..sort(),
    );

    final error = AssignmentService.validateAssignment(
      assignment,
      now: DateTime.now(),
      requireFutureDeadline:
          !_isEditing || _deadline != widget.assignment?.deadline,
    );

    if (error != null) {
      _showMessage(error);
      return;
    }

    setState(() => _isSaving = true);

    try {
      final service = ref.read(assignmentServiceProvider);

      if (_isEditing) {
        await service.updateAssignment(assignment);
      } else {
        await service.createAssignment(assignment);
      }

      if (!mounted) {
        return;
      }

      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        _showMessage(AssignmentService.errorMessage(error));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDeadline(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);

    return '${localizations.formatMediumDate(_deadline)} '
        'at ${TimeOfDay.fromDateTime(_deadline).format(context)}';
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final assignments = ref.watch(assignmentsProvider);

    final courses =
        (profile.asData?.value?.courses ?? [])
            .map(AssignmentService.normalizeCourse)
            .toSet()
            .toList()
          ..sort();

    final availablePrerequisites =
        (assignments.asData?.value ?? <StudyAssignment>[])
            .where((item) => item.id != widget.assignment?.id)
            .toList();

    final selectedCourse = courses.contains(_courseCode) ? _courseCode : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Assignment' : 'Add Assignment'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Assignment Information',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter the information used to generate '
                'your personalized study schedule.',
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _titleController,
                enabled: !_isSaving,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Assignment Title',
                  prefixIcon: Icon(Icons.assignment_outlined),
                ),
                validator: (value) {
                  if (!StudyAssignment.isValidTitle(value ?? '')) {
                    return 'Enter at least 3 characters.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                enabled: !_isSaving,
                maxLines: 3,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Description (Optional)',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedCourse,
                decoration: const InputDecoration(
                  labelText: 'Course',
                  prefixIcon: Icon(Icons.school_outlined),
                ),
                items: courses.map((course) {
                  return DropdownMenuItem(value: course, child: Text(course));
                }).toList(),
                onChanged: _isSaving
                    ? null
                    : (value) {
                        setState(() => _courseCode = value);
                      },
                validator: (value) => value == null ? 'Select a course.' : null,
              ),
              if (courses.isEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  'Add courses to My Profile before creating '
                  'an assignment.',
                ),
              ],
              const SizedBox(height: 20),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.event_outlined),
                  title: const Text('Deadline'),
                  subtitle: Text(_formatDeadline(context)),
                  trailing: const Icon(Icons.edit_calendar),
                  onTap: _isSaving ? null : _selectDeadline,
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _durationController,
                enabled: !_isSaving,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Estimated Study Duration',
                  suffixText: 'minutes',
                  prefixIcon: Icon(Icons.schedule),
                  helperText: '15–2400 minutes',
                ),
                validator: (value) {
                  final minutes = int.tryParse(value?.trim() ?? '');

                  if (minutes == null ||
                      !StudyAssignment.isValidDuration(minutes)) {
                    return 'Enter a duration from 15 to 2400.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 24),
              Text(
                'Difficulty',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              SegmentedButton<AssignmentDifficulty>(
                segments: const [
                  ButtonSegment(
                    value: AssignmentDifficulty.easy,
                    label: Text('Easy'),
                  ),
                  ButtonSegment(
                    value: AssignmentDifficulty.medium,
                    label: Text('Medium'),
                  ),
                  ButtonSegment(
                    value: AssignmentDifficulty.hard,
                    label: Text('Hard'),
                  ),
                ],
                selected: {_difficulty},
                onSelectionChanged: _isSaving
                    ? null
                    : (selection) {
                        setState(() {
                          _difficulty = selection.first;
                        });
                      },
              ),
              const SizedBox(height: 24),
              Text(
                'Prerequisite Assignments',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              const Text(
                'Select assignments that should be completed '
                'before starting this assignment.',
              ),
              const SizedBox(height: 8),
              Text('${_prerequisiteIds.length}/10 selected'),
              if (assignments.isLoading) const LinearProgressIndicator(),
              if (assignments.hasError)
                const Text('Unable to load prerequisite assignments.'),
              if (availablePrerequisites.isEmpty && !assignments.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('No prerequisite assignments available.'),
                ),
              ...availablePrerequisites.map((item) {
                return CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.title),
                  subtitle: Text('${item.courseCode} • ${item.statusLabel}'),
                  value: _prerequisiteIds.contains(item.id),
                  onChanged: _isSaving
                      ? null
                      : (selected) {
                          if (selected == true &&
                              _prerequisiteIds.length >= 10) {
                            _showMessage(
                              'Select a maximum of 10 prerequisites.',
                            );
                            return;
                          }

                          setState(() {
                            if (selected == true) {
                              _prerequisiteIds.add(item.id);
                            } else {
                              _prerequisiteIds.remove(item.id);
                            }
                          });
                        },
                );
              }),
              ..._prerequisiteIds
                  .where(
                    (id) =>
                        !availablePrerequisites.any((item) => item.id == id),
                  )
                  .toList()
                  .map(
                    (id) => ListTile(
                      title: const Text('Unavailable prerequisite'),
                      trailing: IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: _isSaving
                            ? null
                            : () => setState(() => _prerequisiteIds.remove(id)),
                      ),
                    ),
                  ),
              const SizedBox(height: 24),
              FilledButton.icon(
                key: const Key('save_assignment_button'),
                onPressed:
                    _isSaving ||
                        courses.isEmpty ||
                        assignments.isLoading ||
                        assignments.hasError
                    ? null
                    : _save,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _isSaving
                      ? 'Saving...'
                      : _isEditing
                      ? 'Save Changes'
                      : 'Create Assignment',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
