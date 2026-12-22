import 'package:material_ui/material_ui.dart';

import '../../domain/models/daily_task.dart';
import 'collapsible_task_section.dart';
import 'daily_task_card.dart';
import 'task_schedule_card.dart';

/// Tasks that have no date, collapsed by default with a count in the header.
///
/// Open tasks can be added to today or scheduled for another day straight from
/// here; finished ones are shown as plain cards. [tasks] should already be only
/// the undated ones (see `undatedTasks`). The section hides itself when there
/// are none.
class UndatedTasksSection extends StatelessWidget {
  final List<DailyTask> tasks;
  final DateTime today;
  final ValueChanged<DailyTask> onTaskUpdated;
  final ValueChanged<DailyTask> onTaskTapped;
  final ValueChanged<String>? onTaskDeleted;

  const UndatedTasksSection({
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

    return CollapsibleTaskSection(
      storageId: 'undated-tasks',
      icon: Icons.inbox_outlined,
      title: 'Undated',
      count: tasks.length,
      subtitle: 'Tasks without a date',
      children: [
        for (final task in tasks)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: task.isCompleted
                ? DailyTaskCard(
                    task: task,
                    onTaskUpdated: onTaskUpdated,
                    onTaskTapped: onTaskTapped,
                    onTaskDeleted: onTaskDeleted,
                  )
                : TaskScheduleCard(
                    task: task,
                    today: today,
                    onTaskUpdated: onTaskUpdated,
                    onTaskTapped: onTaskTapped,
                    onTaskDeleted: onTaskDeleted,
                    moveLabel: 'Add to today',
                    scheduleLabel: 'Schedule',
                    scheduleHelpText: 'Schedule task',
                    showPin: true,
                  ),
          ),
      ],
    );
  }
}
