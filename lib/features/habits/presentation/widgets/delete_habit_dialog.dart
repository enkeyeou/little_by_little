import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';

/// Asks before deleting a habit. Completes with true if confirmed.
Future<bool?> showDeleteHabitDialog(
  BuildContext context, {
  required String habitName,
}) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Delete habit?'),
      content: Text(
        'Are you sure you want to delete "$habitName"? '
        'Its progress history will also be deleted. '
        'This action cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text(
            'Delete',
            style: TextStyle(color: AppColors.danger),
          ),
        ),
      ],
    ),
  );
}
