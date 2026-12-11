import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/study_session.dart';
import '../../providers/auth_provider.dart';
import '../../providers/session_provider.dart';
import '../../services/session_service.dart';

class SessionFormScreen extends ConsumerStatefulWidget {
  final String groupId;
  final StudySession? session;

  const SessionFormScreen({super.key, required this.groupId, this.session});

  @override
  ConsumerState<SessionFormScreen> createState() => _SessionFormScreenState();
}

class _SessionFormScreenState extends ConsumerState<SessionFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _locationController;

  late DateTime _selectedDate;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;

  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.session != null;

  @override
  void initState() {
    super.initState();

    final session = widget.session;
    final tomorrow = DateTime.now().add(const Duration(days: 1));

    _titleController = TextEditingController(text: session?.title ?? '');

    _descriptionController = TextEditingController(
      text: session?.description ?? '',
    );

    _locationController = TextEditingController(text: session?.location ?? '');

    _selectedDate = session?.startAt.toLocal() ?? tomorrow;

    _startTime = session == null
        ? const TimeOfDay(hour: 14, minute: 0)
        : TimeOfDay.fromDateTime(session.startAt.toLocal());

    _endTime = session == null
        ? const TimeOfDay(hour: 15, minute: 0)
        : TimeOfDay.fromDateTime(session.endAt.toLocal());
  }

  DateTime get _startAt => DateTime(
    _selectedDate.year,
    _selectedDate.month,
    _selectedDate.day,
    _startTime.hour,
    _startTime.minute,
  );

  DateTime get _endAt => DateTime(
    _selectedDate.year,
    _selectedDate.month,
    _selectedDate.day,
    _endTime.hour,
    _endTime.minute,
  );

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );

    if (!mounted || selected == null) return;

    setState(() {
      _selectedDate = selected;
      _errorMessage = null;
    });
  }

  Future<void> _selectTime(bool isStart) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );

    if (!mounted || selected == null) return;

    setState(() {
      if (isStart) {
        _startTime = selected;
      } else {
        _endTime = selected;
      }

      _errorMessage = null;
    });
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

  Future<void> _saveSession() async {
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) return;

    final scheduleError = SessionService.validateSchedule(
      startAt: _startAt,
      endAt: _endAt,
    );

    if (scheduleError != null) {
      setState(() {
        _errorMessage = scheduleError;
      });

      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final profile = ref.read(userProfileProvider).asData?.value;

      final fitsAvailability = SessionService.fitsAvailability(
        startAt: _startAt,
        endAt: _endAt,
        preferences: profile?.preferences ?? {},
      );

      if (!fitsAvailability) {
        final confirmed = await _confirm(
          title: 'Availability Warning',
          message:
              'This session falls outside your saved '
              'study availability. Do you want to continue?',
          buttonText: 'Continue',
        );

        if (!mounted || !confirmed) return;
      }

      if (_isEditing) {
        final confirmed = await _confirm(
          title: 'Revise Session',
          message:
              'Revising this session will reset previous '
              'member responses. Members will need to '
              'accept the updated proposal again.',
          buttonText: 'Revise',
        );

        if (!mounted || !confirmed) return;
      }

      final service = ref.read(sessionServiceProvider);

      if (_isEditing) {
        await service.reviseSession(
          session: widget.session!,
          title: _titleController.text,
          description: _descriptionController.text,
          location: _locationController.text,
          startAt: _startAt,
          endAt: _endAt,
        );
      } else {
        await service.proposeSession(
          groupId: widget.groupId,
          title: _titleController.text,
          description: _descriptionController.text,
          location: _locationController.text,
          startAt: _startAt,
          endAt: _endAt,
        );
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = SessionService.errorMessage(error);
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
    final localizations = MaterialLocalizations.of(context);

    final profile = ref.watch(userProfileProvider).asData?.value;

    final fitsAvailability = SessionService.fitsAvailability(
      startAt: _startAt,
      endAt: _endAt,
      preferences: profile?.preferences ?? {},
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Revise Session' : 'Propose Session'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.event_available_outlined,
                  size: 64,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  _isEditing
                      ? 'Update Your Study Session'
                      : 'Plan a Study Session',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Coordinate a convenient meeting '
                  'with your study group.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _titleController,
                  enabled: !_isSaving,
                  maxLength: 80,
                  validator: SessionService.validateTitle,
                  decoration: const InputDecoration(
                    labelText: 'Session Title',
                    prefixIcon: Icon(Icons.title),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  enabled: !_isSaving,
                  maxLength: 500,
                  minLines: 3,
                  maxLines: 5,
                  validator: SessionService.validateDescription,
                  decoration: const InputDecoration(
                    labelText: 'Description (Optional)',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _locationController,
                  enabled: !_isSaving,
                  maxLength: 120,
                  validator: SessionService.validateLocation,
                  decoration: const InputDecoration(
                    labelText: 'Meeting Location',
                    hintText: 'Library, study room or online',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Schedule',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Card(
                  elevation: 0,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.calendar_today_outlined),
                        title: const Text('Session Date'),
                        subtitle: Text(
                          localizations.formatFullDate(_selectedDate),
                        ),
                        trailing: const Icon(Icons.edit_outlined),
                        onTap: _isSaving ? null : _selectDate,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.schedule),
                        title: const Text('Start Time'),
                        subtitle: Text(_startTime.format(context)),
                        trailing: const Icon(Icons.edit_outlined),
                        onTap: _isSaving ? null : () => _selectTime(true),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.schedule),
                        title: const Text('End Time'),
                        subtitle: Text(_endTime.format(context)),
                        trailing: const Icon(Icons.edit_outlined),
                        onTap: _isSaving ? null : () => _selectTime(false),
                      ),
                    ],
                  ),
                ),
                if (_endAt.isAfter(_startAt))
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      'Duration: '
                      '${_endAt.difference(_startAt).inMinutes} '
                      'minutes',
                    ),
                  ),
                if (!fitsAvailability)
                  const Card(
                    color: Color(0xFFFFF7ED),
                    elevation: 0,
                    child: ListTile(
                      leading: Icon(
                        Icons.warning_amber,
                        color: Color(0xFFB45309),
                      ),
                      title: Text('Outside Your Availability'),
                      subtitle: Text(
                        'This time does not match your '
                        'saved study preferences.',
                      ),
                    ),
                  ),
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _isSaving ? null : _saveSession,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.event_available),
                  label: Text(
                    _isSaving
                        ? 'Saving...'
                        : _isEditing
                        ? 'Save Revision'
                        : 'Propose Session',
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
