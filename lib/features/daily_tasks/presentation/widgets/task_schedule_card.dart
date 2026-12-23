import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/daily_task.dart';
import 'confirm_delete_task.dart';
import 'tag_chip.dart';

/// A task with quick ways to put it on a day: a button that moves it to today
/// and one that opens a date picker. Used by the overdue Backlog (to
/// reschedule) and the Undated section (to schedule).
class TaskScheduleCard extends StatelessWidget {
  final DailyTask task;
  final DateTime today;
  final ValueChanged<DailyTask> onTaskUpdated;
  final ValueChanged<DailyTask> onTaskTapped;

  /// When null, there is no delete button.
  final ValueChanged<String>? onTaskDeleted;

  /// Label for the button that moves the task to [today].
  final String moveLabel;

  /// Label for the button that opens the date picker.
  final String scheduleLabel;

  /// Title shown on the date picker.
  final String scheduleHelpText;

  /// Optional line under the task, such as how overdue it is.
  final String? statusLabel;
  final Color statusColor;
  final Color borderColor;

  /// Whether to show the pin star.
  final bool showPin;

  const TaskScheduleCard({
    super.key,
    required this.task,
    required this.today,
    required this.onTaskUpdated,
    required this.onTaskTapped,
    required this.moveLabel,
    required this.scheduleLabel,
    required this.scheduleHelpText,
    this.onTaskDeleted,
    this.statusLabel,
    this.statusColor = AppColors.warning,
    this.borderColor = AppColors.border,
    this.showPin = false,
  });

  Future<void> _schedule(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: today,
      lastDate: DateTime(today.year + 5, 12, 31),
      helpText: scheduleHelpText,
    );
    if (picked == null) return;

    onTaskUpdated(
      task.copyWith(date: DateTime(picked.year, picked.month, picked.day)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final actionStyle = TextButton.styleFrom(
      foregroundColor: AppColors.primary,
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => onTaskTapped(task),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  onPressed: () =>
                      onTaskUpdated(task.copyWith(isCompleted: true)),
                  tooltip: 'Mark as completed',
                  icon: const Icon(
                    Icons.circle_outlined,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        if (task.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            task.description,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        TagChipList(tagIds: task.tagIds),
                        if (statusLabel != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            statusLabel!,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 4,
                          runSpacing: 0,
                          children: [
                            TextButton(
                              style: actionStyle,
                              onPressed: () =>
                                  onTaskUpdated(task.copyWith(date: today)),
                              child: Text(moveLabel),
                            ),
                            TextButton(
                              style: actionStyle,
                              onPressed: () => _schedule(context),
                              child: Text(scheduleLabel),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (showPin)
                  IconButton(
                    onPressed: () =>
                        onTaskUpdated(task.copyWith(isPinned: !task.isPinned)),
                    tooltip: task.isPinned ? 'Unpin task' : 'Pin task',
                    icon: Icon(
                      task.isPinned
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: task.isPinned
                          ? AppColors.primary
                          : AppColors.textMuted,
                    ),
                  ),
                if (onTaskDeleted != null)
                  IconButton(
                    onPressed: () async {
                      if (await confirmDeleteTask(context, task)) {
                        onTaskDeleted!(task.id);
                      }
                    },
                    tooltip: 'Delete task',
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.textMuted,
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
