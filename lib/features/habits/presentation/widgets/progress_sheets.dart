import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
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
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              formattedDate,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              progressDescription,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 24),
            if (canEdit)
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(sheetContext, true);
                  },
                  child: const Text('Edit Progress'),
                ),
              ),
          ],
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
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              24,
              24,
              24 + MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Edit Progress',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  MaterialLocalizations.of(context).formatFullDate(date),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: Text(
                    '$count ${habit.counterUnit}',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.filledTonal(
                      onPressed: count > 0
                          ? () {
                              setSheetState(() {
                                count = (count - 1).clamp(0, 999999);
                              });
                            }
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    const SizedBox(width: 32),
                    IconButton.filled(
                      onPressed: count < 999999
                          ? () {
                              setSheetState(() {
                                count = (count + 1).clamp(0, 999999);
                              });
                            }
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      await onSave(count);

                      if (!sheetContext.mounted) return;

                      Navigator.pop(sheetContext);
                      await onSaved();
                    },
                    child: const Text('Save Changes'),
                  ),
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
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (context, setSheetState) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Edit Progress',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  MaterialLocalizations.of(context).formatFullDate(date),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 20),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Completed',
                    style: TextStyle(color: AppColors.textPrimary),
                  ),
                  subtitle: Text(
                    isCompleted
                        ? 'This habit was completed.'
                        : 'This habit was not completed.',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  value: isCompleted,
                  activeTrackColor: AppColors.primary,
                  onChanged: (value) {
                    setSheetState(() {
                      isCompleted = value;
                    });
                  },
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      await onSave(isCompleted);

                      if (!sheetContext.mounted) return;

                      Navigator.pop(sheetContext);
                      await onSaved();
                    },
                    child: const Text('Save Changes'),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}
