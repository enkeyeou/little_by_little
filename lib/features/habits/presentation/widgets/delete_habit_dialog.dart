import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/confirm_dialog.dart';

/// Asks before deleting a habit. Completes with true if confirmed.
Future<bool?> showDeleteHabitDialog(
  BuildContext context, {
  required String habitName,
}) {
  return showConfirmDialog(
    context,
    title: 'Delete habit?',
    message:
        '"$habitName" and its history will be removed. To keep the history, '
        'archive it instead.',
    confirmLabel: 'Delete',
    destructive: true,
  );
}
