import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
import '../../domain/models/daily_task.dart';
import '../../domain/overdue_tasks.dart';
import '../../domain/task_sections.dart';
import 'completed_tasks_section.dart';
import 'daily_task_card.dart';
import 'overdue_tasks_section.dart';
import 'reorderable_task_cards.dart';
import 'undated_tasks_section.dart';

/// The List View. From top to bottom:
///
/// Open tasks for Today and Tomorrow, the Undated section, later dates, then
/// the collapsed Completed and Backlog dropdowns, as in the Calendar view.
class TaskListView extends StatefulWidget {
  final List<DailyTask> allTasks;
  final DateTime today;
  final ValueChanged<DailyTask> onTaskUpdated;
  final ValueChanged<DailyTask> onTaskTapped;
  final ValueChanged<String>? onTaskDeleted;

  /// Called with one day's dragged tasks in their new order.
  final ValueChanged<List<DailyTask>>? onReorder;

  const TaskListView({
    super.key,
    required this.allTasks,
    required this.today,
    required this.onTaskUpdated,
    required this.onTaskTapped,
    this.onTaskDeleted,
    this.onReorder,
  });

  @override
  State<TaskListView> createState() => _TaskListViewState();
}

class _TaskListViewState extends State<TaskListView> {
  /// How many days of completed tasks are added at a time.
  static const int _completedPageSize = 7;

  int _visibleCompletedDays = _completedPageSize;

  Widget _block(TaskSection section) {
    return _SectionBlock(
      section: section,
      onTaskUpdated: widget.onTaskUpdated,
      onTaskTapped: widget.onTaskTapped,
      onTaskDeleted: widget.onTaskDeleted,
      onReorder: widget.onReorder,
    );
  }

  /// Completed tasks from every date, the latest day first.
  Widget _completedSection(List<DailyTask> completed) {
    final days = buildTaskSections(completed, today: widget.today)
      ..sort((a, b) => b.date.compareTo(a.date));
    final shown = days.take(_visibleCompletedDays);

    return CompletedTasksSection(
      // Stays open while the list rebuilds.
      key: const PageStorageKey<String>('list-completed'),
      count: completed.length,
      children: [
        for (final day in shown) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
              child: Text(
                day.label,
                style: TextStyle(
                  color: context.colors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          for (final task in day.tasks)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DailyTaskCard(
                task: task,
                onTaskUpdated: widget.onTaskUpdated,
                onTaskTapped: widget.onTaskTapped,
                onTaskDeleted: widget.onTaskDeleted,
              ),
            ),
        ],
        if (days.length > _visibleCompletedDays)
          Center(
            child: TextButton(
              onPressed: () =>
                  setState(() => _visibleCompletedDays += _completedPageSize),
              style: TextButton.styleFrom(
                foregroundColor: context.colors.primary,
              ),
              child: const Text('Show earlier days'),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Undated tasks, finished or not, stay in their own section.
    final dated = widget.allTasks.where((task) => !task.isUndated);
    final completed = dated.where((task) => task.isCompleted).toList();
    final overdue = overdueTasks(widget.allTasks, today: widget.today);
    final undated = undatedTasks(widget.allTasks);

    // Open tasks from today on. Unfinished past ones are in the Backlog.
    final sections = buildTaskSections(
      dated.where((task) => !task.isCompleted),
      today: widget.today,
    ).where((s) => s.kind != TaskSectionKind.past).toList();

    final soon = sections
        .where((s) => s.kind != TaskSectionKind.upcoming)
        .toList();
    final upcoming = sections
        .where((s) => s.kind == TaskSectionKind.upcoming)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (sections.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _EmptyMessage(
              hasUndatedTasks: undated.isNotEmpty,
              hasPastTasks: completed.isNotEmpty || overdue.isNotEmpty,
            ),
          ),
        for (final section in soon) _block(section),
        if (undated.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: UndatedTasksSection(
              tasks: undated,
              today: widget.today,
              onTaskUpdated: widget.onTaskUpdated,
              onTaskTapped: widget.onTaskTapped,
              onTaskDeleted: widget.onTaskDeleted,
            ),
          ),
        for (final section in upcoming) _block(section),
        if (completed.isNotEmpty) _completedSection(completed),
        if (overdue.isNotEmpty) ...[
          const SizedBox(height: 8),
          OverdueTasksSection(
            tasks: overdue,
            today: widget.today,
            onTaskUpdated: widget.onTaskUpdated,
            onTaskTapped: widget.onTaskTapped,
            onTaskDeleted: widget.onTaskDeleted,
          ),
        ],
      ],
    );
  }
}

class _SectionBlock extends StatelessWidget {
  final TaskSection section;
  final ValueChanged<DailyTask> onTaskUpdated;
  final ValueChanged<DailyTask> onTaskTapped;
  final ValueChanged<String>? onTaskDeleted;
  final ValueChanged<List<DailyTask>>? onReorder;

  const _SectionBlock({
    required this.section,
    required this.onTaskUpdated,
    required this.onTaskTapped,
    required this.onTaskDeleted,
    required this.onReorder,
  });

  @override
  Widget build(BuildContext context) {
    final isToday = section.kind == TaskSectionKind.today;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    section.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isToday
                          ? context.colors.primary
                          : context.colors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${section.tasks.length} remaining',
                  style: TextStyle(
                    color: context.colors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          ReorderableTaskCards(
            tasks: section.tasks,
            onTaskUpdated: onTaskUpdated,
            onTaskTapped: onTaskTapped,
            onTaskDeleted: onTaskDeleted,
            onReorder: onReorder,
          ),
        ],
      ),
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  final bool hasUndatedTasks;

  /// Whether there is anything in Completed or the Backlog.
  final bool hasPastTasks;

  const _EmptyMessage({
    required this.hasUndatedTasks,
    required this.hasPastTasks,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.colors.border),
      ),
      child: Column(
        children: [
          Icon(
            Icons.checklist_rounded,
            color: context.colors.primary,
            size: 40,
          ),
          const SizedBox(height: 16),
          Text(
            hasPastTasks
                ? 'Nothing coming up'
                : hasUndatedTasks
                ? 'No dated tasks yet'
                : 'Nothing on your list yet.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.colors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasPastTasks
                ? 'Add a task when you are ready for the next step.'
                : hasUndatedTasks
                ? 'Give a task a date and it will appear here, grouped by day.'
                : 'Add a small task and get started.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.colors.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
