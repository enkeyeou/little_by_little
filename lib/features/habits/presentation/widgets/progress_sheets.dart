import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../domain/models/habit.dart';
import '../../domain/models/habit_progress.dart';

/// Shows one day's progress. Completes with true if the person chose to edit.
Future<bool?> showDateProgressSheet(
  BuildContext context, {
  required String formattedDate,
  required String progressDescription,
  required bool canEdit,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) {
      return AppSheet(
        title: formattedDate,
        actionLabel: canEdit ? 'Edit progress' : null,
        onAction: () => Navigator.pop(sheetContext, true),
        child: Text(
          progressDescription,
          style: TextStyle(color: context.colors.textSecondary, fontSize: 16),
        ),
      );
    },
  );
}

/// Edits the count logged on [date].
///
/// [onSave] stores the new count, and [onSaved] runs once the sheet is closed.
Future<void> showCounterProgressEditor(
  BuildContext context, {
  required Habit habit,
  required DateTime date,
  required HabitProgress? progress,
  required Future<void> Function(int count) onSave,
  required Future<void> Function() onSaved,
}) async {
  int count = progress?.count ?? 0;

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          return AppSheet(
            title: 'Edit progress',
            subtitle: MaterialLocalizations.of(context).formatFullDate(date),
            actionLabel: 'Save changes',
            onAction: () async {
              await onSave(count);

              if (!sheetContext.mounted) return;

              Navigator.pop(sheetContext);
              await onSaved();
            },
            child: Row(
              children: [
                IconButton.filledTonal(
                  tooltip: 'Decrease',
                  onPressed: count > 0
                      ? () => setSheetState(() => count--)
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: Text(
                    '$count ${habit.counterUnit}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: context.colors.textPrimary,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton.filled(
                  tooltip: 'Increase',
                  onPressed: count < 999999
                      ? () => setSheetState(() => count++)
                      : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

/// Edits whether the habit was completed on [date].
///
/// [onSave] stores the choice, and [onSaved] runs once the sheet is closed.
Future<void> showCompletionProgressEditor(
  BuildContext context, {
  required DateTime date,
  required HabitProgress? progress,
  required Future<void> Function(bool isCompleted) onSave,
  required Future<void> Function() onSaved,
}) async {
  bool isCompleted = progress?.isCompleted ?? false;

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          return AppSheet(
            title: 'Edit progress',
            subtitle: MaterialLocalizations.of(context).formatFullDate(date),
            actionLabel: 'Save changes',
            onAction: () async {
              await onSave(isCompleted);

              if (!sheetContext.mounted) return;

              Navigator.pop(sheetContext);
              await onSaved();
            },
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Completed',
                style: TextStyle(color: context.colors.textPrimary),
              ),
              value: isCompleted,
              activeTrackColor: context.colors.primary,
              onChanged: (value) => setSheetState(() => isCompleted = value),
            ),
          );
        },
      );
    },
  );
}
