import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';

/// Turns a habit's reminder on or off, and picks its time.
class HabitReminderField extends StatelessWidget {
  /// Minutes after midnight, or null when the reminder is off.
  final int? minutes;
  final ValueChanged<int?> onChanged;

  const HabitReminderField({
    super.key,
    required this.minutes,
    required this.onChanged,
  });

  static const _defaultMinutes = 9 * 60;

  TimeOfDay _timeOf(int minutes) =>
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);

  Future<void> _pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _timeOf(minutes ?? _defaultMinutes),
    );
    if (picked != null) onChanged(picked.hour * 60 + picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final current = minutes;

    return ListTile(
      onTap: () => _pickTime(context),
      tileColor: context.colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: Icon(
        Icons.notifications_outlined,
        color: context.colors.primary,
      ),
      title: Text(
        current == null ? 'Off' : _timeOf(current).format(context),
        style: TextStyle(color: context.colors.textPrimary),
      ),
      trailing: Switch(
        value: current != null,
        onChanged: (on) => on ? _pickTime(context) : onChanged(null),
      ),
    );
  }
}
