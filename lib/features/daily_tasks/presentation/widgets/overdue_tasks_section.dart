import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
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
        leading: Icon(
          Icons.schedule_rounded,
          color: context.colors.warning,
          size: 21,
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                'Backlog',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.colors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: context.colors.warning.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${tasks.length}',
                style: TextStyle(
                  color: context.colors.warning,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        subtitle: Text(
          'Unfinished tasks from earlier days',
          style: TextStyle(color: context.colors.textSecondary, fontSize: 12),
        ),
        iconColor: context.colors.textSecondary,
        collapsedIconColor: context.colors.textSecondary,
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
                borderColor: context.colors.warning.withValues(alpha: 0.25),
              ),
            ),
        ],
      ),
    );
  }
}
