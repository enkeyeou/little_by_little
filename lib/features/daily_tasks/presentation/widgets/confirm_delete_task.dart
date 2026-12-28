import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/confirm_dialog.dart';
import '../../domain/models/daily_task.dart';

/// Asks before a task is permanently deleted. Returns true only if confirmed.
Future<bool> confirmDeleteTask(BuildContext context, DailyTask task) async {
  return showConfirmDialog(
    context,
    title: 'Delete task?',
    message: '"${task.title}" will be removed.',
    confirmLabel: 'Delete',
    destructive: true,
  );
}
