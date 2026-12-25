import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/daily_task.dart';
import 'confirm_delete_task.dart';
import 'tag_chip.dart';

/// One task: a completion circle, title and description, a pin, and (when
/// [onTaskDeleted] is given) a delete button that asks first.
class DailyTaskCard extends StatelessWidget {
  final DailyTask task;
  final ValueChanged<DailyTask> onTaskUpdated;
  final ValueChanged<DailyTask> onTaskTapped;

  /// When null, there is no delete button on the card.
  final ValueChanged<String>? onTaskDeleted;

  /// Shown at the end of the card when the task can be dragged.
  final Widget? dragHandle;

  const DailyTaskCard({
    super.key,
    required this.task,
    required this.onTaskUpdated,
    required this.onTaskTapped,
    this.onTaskDeleted,
    this.dragHandle,
  });

  @override
  Widget build(BuildContext context) {
    // The card is a Material, so the tap ripple shows on top of its colour.
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: () => onTaskTapped(task),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              IconButton(
                onPressed: () => onTaskUpdated(
                  task.copyWith(isCompleted: !task.isCompleted),
                ),
                tooltip: task.isCompleted
                    ? 'Mark as not completed'
                    : 'Mark as completed',
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, animation) => ScaleTransition(
                    scale: animation,
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: Icon(
                    task.isCompleted
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    key: ValueKey(task.isCompleted),
                    color: task.isCompleted
                        ? AppColors.primary
                        : AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                      style: TextStyle(
                        color: task.isCompleted
                            ? AppColors.textMuted
                            : AppColors.textPrimary,
                        decoration: task.isCompleted
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                      child: Text(task.title),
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
                  ],
                ),
              ),
              if (!task.isCompleted)
                IconButton(
                  onPressed: () =>
                      onTaskUpdated(task.copyWith(isPinned: !task.isPinned)),
                  icon: Icon(
                    task.isPinned
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: task.isPinned
                        ? AppColors.primary
                        : AppColors.textMuted,
                  ),
                  tooltip: task.isPinned ? 'Unpin task' : 'Pin task',
                ),
              if (onTaskDeleted != null)
                IconButton(
                  onPressed: () async {
                    if (await confirmDeleteTask(context, task)) {
                      onTaskDeleted!(task.id);
                    }
                  },
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.textMuted,
                  ),
                  tooltip: 'Delete task',
                ),
              ?dragHandle,
            ],
          ),
        ),
      ),
    );
  }
}
