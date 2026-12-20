import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/daily_task.dart';
import '../../domain/overdue_tasks.dart';

/// The Backlog: unfinished tasks from earlier days, collapsed by default.
///
/// [tasks] should already be the overdue ones (see `overdueTasks`). The
/// section hides itself when there is nothing overdue.
class OverdueTasksSection extends StatelessWidget {
  final List<DailyTask> tasks;
  final DateTime today;
  final ValueChanged<DailyTask> onTaskUpdated;
  final ValueChanged<DailyTask> onTaskTapped;

  /// When null, tasks can't be deleted from the backlog.
  final ValueChanged<String>? onTaskDeleted;

  const OverdueTasksSection({
    super.key,
    required this.tasks,
    required this.today,
    required this.onTaskUpdated,
    required this.onTaskTapped,
    this.onTaskDeleted,
  });

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) return const SizedBox.shrink();

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: const PageStorageKey<String>('overdue-backlog'),
        initiallyExpanded: false,
        tilePadding: const EdgeInsets.symmetric(horizontal: 4),
        childrenPadding: const EdgeInsets.only(top: 8),
        leading: const Icon(
          Icons.schedule_rounded,
          color: AppColors.warning,
          size: 21,
        ),
        title: Row(
          children: [
            const Flexible(
              child: Text(
                'Backlog',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${tasks.length}',
                style: const TextStyle(
                  color: AppColors.warning,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        subtitle: const Text(
          'Unfinished tasks from earlier days',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        iconColor: AppColors.textSecondary,
        collapsedIconColor: AppColors.textSecondary,
        children: [
          for (final task in tasks)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _OverdueTaskCard(
                task: task,
                today: today,
                onTaskUpdated: onTaskUpdated,
                onTaskTapped: onTaskTapped,
                onTaskDeleted: onTaskDeleted,
              ),
            ),
        ],
      ),
    );
  }
}

class _OverdueTaskCard extends StatelessWidget {
  final DailyTask task;
  final DateTime today;
  final ValueChanged<DailyTask> onTaskUpdated;
  final ValueChanged<DailyTask> onTaskTapped;
  final ValueChanged<String>? onTaskDeleted;

  const _OverdueTaskCard({
    required this.task,
    required this.today,
    required this.onTaskUpdated,
    required this.onTaskTapped,
    required this.onTaskDeleted,
  });

  Future<void> _reschedule(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: today,
      lastDate: DateTime(today.year + 5, 12, 31),
      helpText: 'Reschedule task',
    );
    if (picked == null) return;

    onTaskUpdated(
      task.copyWith(date: DateTime(picked.year, picked.month, picked.day)),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete task?'),
        content: Text(
          '"${task.title}" will be permanently removed. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );

    if (shouldDelete == true) onTaskDeleted?.call(task.id);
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
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.25)),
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
                        const SizedBox(height: 6),
                        Text(
                          describeOverdue(task.date, today: today),
                          style: const TextStyle(
                            color: AppColors.warning,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 4,
                          runSpacing: 0,
                          children: [
                            TextButton(
                              style: actionStyle,
                              onPressed: () =>
                                  onTaskUpdated(task.copyWith(date: today)),
                              child: const Text('Move to today'),
                            ),
                            TextButton(
                              style: actionStyle,
                              onPressed: () => _reschedule(context),
                              child: const Text('Reschedule'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (onTaskDeleted != null)
                  IconButton(
                    onPressed: () => _confirmDelete(context),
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
