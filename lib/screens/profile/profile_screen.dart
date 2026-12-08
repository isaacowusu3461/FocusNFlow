import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/validators.dart';
import '../../models/app_user.dart';
import '../../providers/profile_provider.dart';
import '../../services/auth_service.dart';
import '../../services/profile_service.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  final AppUser user;

  const ProfileScreen({super.key, required this.user});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;

  final _courseController = TextEditingController();

  late List<String> _courses;
  late Set<String> _availableDays;

  late TimeOfDay _startTime;
  late TimeOfDay _endTime;

  late bool _allowGroupInvites;
  late bool _allowStudyReminders;
  late bool _shareEmail;

  bool _isSaving = false;
  bool _isDirty = false;

  String? _courseError;

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController();
    _loadProfile();
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Do not overwrite changes that the user is still editing.
    if (!_isDirty && !_isSaving) {
      _loadProfile();
    }
  }

  TimeOfDay _readTime(dynamic value, int fallback) {
    final minutes = value is int && value >= 0 && value < 1440
        ? value
        : fallback;

    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  void _loadProfile() {
    final preferences = widget.user.preferences;

    _nameController.text = widget.user.displayName;

    _courses = List<String>.from(widget.user.courses);

    final storedDays = preferences['availableDays'];

    _availableDays = storedDays is List
        ? storedDays.whereType<String>().toSet()
        : <String>{};

    _startTime = _readTime(preferences['studyStartMinutes'], 9 * 60);

    _endTime = _readTime(preferences['studyEndMinutes'], 17 * 60);

    _allowGroupInvites = preferences['allowGroupInvites'] == true;

    _allowStudyReminders = preferences['allowStudyReminders'] == true;

    _shareEmail = preferences['shareEmail'] == true;
  }

  int _toMinutes(TimeOfDay time) {
    return time.hour * 60 + time.minute;
  }

  void _addCourse() {
    if (_isSaving) return;

    final course = _courseController.text
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceFirstMapped(
          RegExp(r'^([A-Z]+)([0-9])'),
          (match) => '${match[1]} ${match[2]}',
        );

    if (!ProfileService.isValidCourse(course)) {
      setState(() {
        _courseError = 'Enter a valid course code, such as CSC 6360';
      });
      return;
    }

    if (_courses.contains(course)) {
      setState(() {
        _courseError = 'This course has already been added';
      });
      return;
    }

    if (_courses.length >= 20) {
      setState(() {
        _courseError = 'You can add up to 20 courses';
      });
      return;
    }

    setState(() {
      _courses.add(course);
      _courses.sort();
      _courseController.clear();
      _courseError = null;
      _isDirty = true;
    });
  }

  void _removeCourse(String course) {
    if (_isSaving) return;

    setState(() {
      _courses.remove(course);
      _isDirty = true;
    });
  }

  Future<void> _selectTime({required bool isStart}) async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );

    if (!mounted || selectedTime == null) return;

    setState(() {
      if (isStart) {
        _startTime = selectedTime;
      } else {
        _endTime = selectedTime;
      }

      _isDirty = true;
    });
  }

  Future<void> _saveProfile() async {
    if (_isSaving || !_formKey.currentState!.validate()) {
      return;
    }

    final startMinutes = _toMinutes(_startTime);
    final endMinutes = _toMinutes(_endTime);

    if (!ProfileService.isValidAvailability(startMinutes, endMinutes)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Study end time must be after the start time.'),
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    try {
      // Preserve preferences introduced by other features.
      final preferences = {
        ...widget.user.preferences,
        'availableDays': _days.where(_availableDays.contains).toList(),
        'studyStartMinutes': startMinutes,
        'studyEndMinutes': endMinutes,
        'allowGroupInvites': _allowGroupInvites,
        'allowStudyReminders': _allowStudyReminders,
        'shareEmail': _shareEmail,
      };

      await ref
          .read(profileServiceProvider)
          .updateProfile(
            displayName: _nameController.text,
            courses: _courses,
            preferences: preferences,
          );

      if (!mounted) return;

      setState(() {
        _isDirty = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AuthService.errorMessage(error))));
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _courseController.dispose();
    super.dispose();
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const PageStorageKey('profile_scroll'),
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: CircleAvatar(
                radius: 44,
                backgroundImage: widget.user.photoUrl.isNotEmpty
                    ? NetworkImage(widget.user.photoUrl)
                    : null,
                child: widget.user.photoUrl.isEmpty
                    ? const Icon(Icons.person_outline, size: 44)
                    : null,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.user.displayName,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(widget.user.email, textAlign: TextAlign.center),

            _sectionTitle('Personal Information'),

            TextFormField(
              controller: _nameController,
              validator: Validators.name,
              enabled: !_isSaving,
              onChanged: (_) {
                _isDirty = true;
              },
              decoration: const InputDecoration(
                labelText: 'Full Name',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Email Address',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              child: Text(widget.user.email),
            ),
            const SizedBox(height: 6),
            const Text(
              'Your account email cannot be edited here.',
              style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
            ),

            _sectionTitle('My Courses'),

            const Text('Add the courses you are currently taking.'),
            const SizedBox(height: 12),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _courseController,
                    enabled: !_isSaving,
                    textCapitalization: TextCapitalization.characters,
                    onSubmitted: (_) => _addCourse(),
                    decoration: InputDecoration(
                      labelText: 'Course Code',
                      hintText: 'CSC 6360',
                      errorText: _courseError,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _isSaving ? null : _addCourse,
                  child: const Text('Add'),
                ),
              ],
            ),

            const SizedBox(height: 12),

            if (_courses.isEmpty)
              const Text('No courses added yet.')
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _courses.map((course) {
                  return InputChip(
                    label: Text(course),
                    deleteButtonTooltipMessage: 'Remove $course',
                    onDeleted: _isSaving ? null : () => _removeCourse(course),
                  );
                }).toList(),
              ),

            _sectionTitle('Study Availability'),

            const Text('Select the days you are usually available.'),
            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _days.map((day) {
                return FilterChip(
                  label: Text(day),
                  selected: _availableDays.contains(day),
                  onSelected: _isSaving
                      ? null
                      : (selected) {
                          setState(() {
                            if (selected) {
                              _availableDays.add(day);
                            } else {
                              _availableDays.remove(day);
                            }

                            _isDirty = true;
                          });
                        },
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            Card(
              elevation: 0,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.schedule),
                    title: const Text('Study Start Time'),
                    subtitle: Text(_startTime.format(context)),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: _isSaving ? null : () => _selectTime(isStart: true),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.schedule),
                    title: const Text('Study End Time'),
                    subtitle: Text(_endTime.format(context)),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: _isSaving ? null : () => _selectTime(isStart: false),
                  ),
                ],
              ),
            ),

            _sectionTitle('Contact Preferences'),

            Card(
              elevation: 0,
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Group Invitations'),
                    subtitle: const Text('Allow invitations to study groups'),
                    value: _allowGroupInvites,
                    onChanged: _isSaving
                        ? null
                        : (value) {
                            setState(() {
                              _allowGroupInvites = value;
                              _isDirty = true;
                            });
                          },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Study Reminders'),
                    subtitle: const Text('Enable study reminder preferences'),
                    value: _allowStudyReminders,
                    onChanged: _isSaving
                        ? null
                        : (value) {
                            setState(() {
                              _allowStudyReminders = value;
                              _isDirty = true;
                            });
                          },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Share Email'),
                    subtitle: const Text(
                      'Allow email sharing with study '
                      'group members when supported',
                    ),
                    value: _shareEmail,
                    onChanged: _isSaving
                        ? null
                        : (value) {
                            setState(() {
                              _shareEmail = value;
                              _isDirty = true;
                            });
                          },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            FilledButton.icon(
              key: const Key('save_profile_button'),
              onPressed: _isSaving ? null : _saveProfile,
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_isSaving ? 'Saving...' : 'Save Changes'),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
