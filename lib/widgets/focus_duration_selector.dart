import 'package:flutter/material.dart';

import '../services/focus_timer_service.dart';

class FocusDurationSelector extends StatelessWidget {
  final int selectedMinutes;
  final bool enabled;
  final ValueChanged<int> onChanged;

  const FocusDurationSelector({
    super.key,
    required this.selectedMinutes,
    required this.enabled,
    required this.onChanged,
  });

  Future<void> _selectCustomDuration(BuildContext context) async {
    final controller = TextEditingController(text: selectedMinutes.toString());

    final formKey = GlobalKey<FormState>();

    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Custom Focus Duration'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Minutes',
                helperText: 'Choose between 1 and 120',
              ),
              validator: (value) {
                final minutes = int.tryParse(value?.trim() ?? '');

                if (minutes == null ||
                    !FocusTimerService.isValidDuration(minutes)) {
                  return 'Enter a value from 1 to 120.';
                }

                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) {
                  return;
                }

                Navigator.pop(dialogContext, int.parse(controller.text.trim()));
              },
              child: const Text('Apply'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (result != null && context.mounted) {
      onChanged(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    const presets = [15, 25, 45, 60];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Focus Duration',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...presets.map((minutes) {
              return ChoiceChip(
                label: Text('$minutes min'),
                selected: selectedMinutes == minutes,
                onSelected: enabled ? (_) => onChanged(minutes) : null,
              );
            }),
            ChoiceChip(
              label: Text(
                presets.contains(selectedMinutes)
                    ? 'Custom'
                    : '$selectedMinutes min',
              ),
              selected: !presets.contains(selectedMinutes),
              onSelected: enabled
                  ? (_) => _selectCustomDuration(context)
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}
