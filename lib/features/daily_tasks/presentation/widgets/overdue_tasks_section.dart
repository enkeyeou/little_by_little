import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/daily_task.dart';
import '../../domain/overdue_tasks.dart';
import 'task_schedule_card.dart';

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
              child: TaskScheduleCard(
                task: task,
                today: today,
                onTaskUpdated: onTaskUpdated,
                onTaskTapped: onTaskTapped,
                onTaskDeleted: onTaskDeleted,
                moveLabel: 'Move to today',
                scheduleLabel: 'Reschedule',
                scheduleHelpText: 'Reschedule task',
                statusLabel: describeOverdue(task.date!, today: today),
                borderColor: AppColors.warning.withValues(alpha: 0.25),
              ),
            ),
        ],
      ),
    );
  }
}
