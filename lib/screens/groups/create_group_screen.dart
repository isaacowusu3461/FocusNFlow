
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_user.dart';
import '../../providers/group_provider.dart';
import '../../services/group_service.dart';

class CreateGroupScreen extends ConsumerStatefulWidget {
  final AppUser user;

  const CreateGroupScreen({
    super.key,
    required this.user,
  });

  @override
  ConsumerState<CreateGroupScreen> createState() =>
      _CreateGroupScreenState();
}

class _CreateGroupScreenState
    extends ConsumerState<CreateGroupScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _selectedCourse;
  int _maxMembers = 6;

  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    if (widget.user.courses.isNotEmpty) {
      _selectedCourse = widget.user.courses.first;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _createGroup() async {
    if (_isSaving || !_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedCourse == null) {
      setState(() {
        _errorMessage = 'Select a course first.';
      });

      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final groupId = await ref
          .read(groupServiceProvider)
          .createGroup(
            name: _nameController.text,
            description: _descriptionController.text,
            courseCode: _selectedCourse!,
            maxMembers: _maxMembers,
          );

      if (!mounted) return;

      Navigator.of(context).pop(groupId);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = GroupService.errorMessage(error);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final courses = widget.user.courses.toSet().toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Study Group'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.group_add_outlined,
                  size: 64,
                  color: Color(0xFF2563EB),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Study Together',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Create a group and collaborate '
                  'with students taking the same course.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _nameController,
                  enabled: !_isSaving,
                  maxLength: 60,
                  validator: GroupService.validateName,
                  decoration: const InputDecoration(
                    labelText: 'Group Name',
                    hintText: 'Mobile Development Group',
                    prefixIcon: Icon(Icons.groups_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCourse,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Course',
                    prefixIcon: Icon(Icons.menu_book),
                  ),
                  items: courses.map((course) {
                    return DropdownMenuItem(
                      value: course,
                      child: Text(course),
                    );
                  }).toList(),
                  onChanged: _isSaving
                      ? null
                      : (value) {
                          setState(() {
                            _selectedCourse = value;
                          });
                        },
                  validator: (value) {
                    return value == null
                        ? 'Select a course'
                        : null;
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _descriptionController,
                  enabled: !_isSaving,
                  minLines: 4,
                  maxLines: 6,
                  maxLength: 500,
                  validator:
                      GroupService.validateDescription,
                  decoration: const InputDecoration(
                    labelText: 'Group Description',
                    hintText: 'Describe your study goals...',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Maximum Members: $_maxMembers',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                Slider(
                  value: _maxMembers.toDouble(),
                  min: 2,
                  max: 20,
                  divisions: 18,
                  label: '$_maxMembers',
                  onChanged: _isSaving
                      ? null
                      : (value) {
                          setState(() {
                            _maxMembers = value.round();
                          });
                        },
                ),
                const Text(
                  'The group owner is included '
                  'in the maximum capacity.',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 20),
                if (courses.isEmpty)
                  const Text(
                    'Add a course to your profile '
                    'before creating a group.',
                    style: TextStyle(color: Colors.red),
                  ),
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: 16,
                    ),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                        color: Theme.of(context)
                            .colorScheme
                            .error,
                      ),
                    ),
                  ),
                FilledButton.icon(
                  onPressed: _isSaving || courses.isEmpty
                      ? null
                      : _createGroup,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.group_add),
                  label: Text(
                    _isSaving
                        ? 'Creating...'
                        : 'Create Group',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
