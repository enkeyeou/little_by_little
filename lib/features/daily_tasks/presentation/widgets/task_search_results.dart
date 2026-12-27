import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/daily_task.dart';
import '../../domain/task_sections.dart';
import 'daily_task_card.dart';

/// The tasks matching a search, each under its day.
class TaskSearchResults extends StatelessWidget {
  /// More than this and the person is asked to narrow the search.
  static const int _limit = 50;

  /// The matches, already in order.
  final List<DailyTask> tasks;
  final DateTime today;
  final ValueChanged<DailyTask> onTaskUpdated;
  final ValueChanged<DailyTask> onTaskTapped;
  final ValueChanged<String>? onTaskDeleted;

  const TaskSearchResults({
    super.key,
    required this.tasks,
    required this.today,
    required this.onTaskUpdated,
    required this.onTaskTapped,
    this.onTaskDeleted,
  });

  String _dayOf(DailyTask task) {
    final date = task.date;
    return date == null ? 'Undated' : describeTaskDay(date, today: today);
  }

  Widget _note(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) return _note('No tasks match your search.');

    final shown = tasks.take(_limit).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, task) in shown.indexed) ...[
          if (index == 0 || _dayOf(task) != _dayOf(shown[index - 1]))
            _note(_dayOf(task)),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DailyTaskCard(
              task: task,
              onTaskUpdated: onTaskUpdated,
              onTaskTapped: onTaskTapped,
              onTaskDeleted: onTaskDeleted,
            ),
          ),
        ],
        if (tasks.length > _limit)
          _note('Showing the first $_limit. Type more to narrow it down.'),
      ],
    );
  }
}
