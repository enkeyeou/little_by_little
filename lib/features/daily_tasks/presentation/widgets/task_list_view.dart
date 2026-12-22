import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/daily_task.dart';
import '../../domain/task_sections.dart';
import 'collapsible_task_section.dart';
import 'daily_task_card.dart';
import 'undated_tasks_section.dart';

/// The List View. From top to bottom:
///
/// Today and Tomorrow, the Undated section, later dates, then Yesterday and
/// Earlier, which are collapsed so past days don't push everything else down.
class TaskListView extends StatefulWidget {
  final List<DailyTask> allTasks;
  final DateTime today;
  final ValueChanged<DailyTask> onTaskUpdated;
  final ValueChanged<DailyTask> onTaskTapped;
  final ValueChanged<String>? onTaskDeleted;

  const TaskListView({
    super.key,
    required this.allTasks,
    required this.today,
    required this.onTaskUpdated,
    required this.onTaskTapped,
    this.onTaskDeleted,
  });

  @override
  State<TaskListView> createState() => _TaskListViewState();
}

class _TaskListViewState extends State<TaskListView> {
  static const int _earlierPageSize = 7;

  int _visibleEarlier = _earlierPageSize;

  static String _unfinishedSummary(int remaining) =>
      remaining == 0 ? 'All done' : '$remaining unfinished';

  Widget _cards(List<DailyTask> tasks) {
    return Column(
      children: [
        for (final task in tasks)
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
    );
  }

  Widget _block(TaskSection section) {
    return _SectionBlock(
      section: section,
      onTaskUpdated: widget.onTaskUpdated,
      onTaskTapped: widget.onTaskTapped,
      onTaskDeleted: widget.onTaskDeleted,
    );
  }

  Widget _yesterdaySection(TaskSection section) {
    final remaining = section.remaining;

    return CollapsibleTaskSection(
      storageId: 'list-yesterday',
      icon: Icons.history_rounded,
      title: 'Yesterday',
      count: section.tasks.length,
      subtitle: _unfinishedSummary(remaining),
      subtitleColor: remaining > 0
          ? AppColors.warning
          : AppColors.textSecondary,
      children: [_cards(section.tasks)],
    );
  }

  Widget _earlierSection(List<TaskSection> sections) {
    final total = sections.fold<int>(0, (sum, s) => sum + s.tasks.length);
    final remaining = sections.fold<int>(0, (sum, s) => sum + s.remaining);
    final shown = sections.take(_visibleEarlier).toList();

    return CollapsibleTaskSection(
      storageId: 'list-earlier',
      icon: Icons.inventory_2_outlined,
      title: 'Earlier',
      count: total,
      subtitle: _unfinishedSummary(remaining),
      subtitleColor: remaining > 0
          ? AppColors.warning
          : AppColors.textSecondary,
      children: [
        for (final section in shown) _block(section),
        if (sections.length > shown.length)
          Center(
            child: TextButton(
              onPressed: () =>
                  setState(() => _visibleEarlier += _earlierPageSize),
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              child: const Text('Show earlier days'),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final sections = buildTaskSections(widget.allTasks, today: widget.today);
    final undated = undatedTasks(widget.allTasks);

    final soon = sections
        .where(
          (s) =>
              s.kind == TaskSectionKind.today ||
              s.kind == TaskSectionKind.tomorrow,
        )
        .toList();
    final upcoming = sections
        .where((s) => s.kind == TaskSectionKind.upcoming)
        .toList();
    final past = sections.where((s) => s.kind == TaskSectionKind.past).toList();
    final yesterday = past.where((s) => s.daysFromToday == -1).toList();
    final earlier = past.where((s) => s.daysFromToday < -1).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (sections.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _EmptyMessage(hasUndatedTasks: undated.isNotEmpty),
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
        if (yesterday.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _yesterdaySection(yesterday.single),
          ),
        if (earlier.isNotEmpty) _earlierSection(earlier),
      ],
    );
  }
}

class _SectionBlock extends StatelessWidget {
  final TaskSection section;
  final ValueChanged<DailyTask> onTaskUpdated;
  final ValueChanged<DailyTask> onTaskTapped;
  final ValueChanged<String>? onTaskDeleted;

  const _SectionBlock({
    required this.section,
    required this.onTaskUpdated,
    required this.onTaskTapped,
    required this.onTaskDeleted,
  });

  @override
  Widget build(BuildContext context) {
    final isToday = section.kind == TaskSectionKind.today;
    final isPast = section.kind == TaskSectionKind.past;
    final remaining = section.remaining;

    final String summary;
    if (remaining == 0) {
      summary = 'All done';
    } else {
      summary = isPast ? '$remaining unfinished' : '$remaining remaining';
    }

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
                          ? AppColors.primary
                          : isPast
                          ? AppColors.textSecondary
                          : AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  summary,
                  style: TextStyle(
                    color: isPast && remaining > 0
                        ? AppColors.warning
                        : AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          for (final task in section.tasks)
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
      ),
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  final bool hasUndatedTasks;

  const _EmptyMessage({required this.hasUndatedTasks});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.checklist_rounded,
            color: AppColors.primary,
            size: 40,
          ),
          const SizedBox(height: 16),
          Text(
            hasUndatedTasks
                ? 'No dated tasks yet'
                : 'Nothing on your list yet.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasUndatedTasks
                ? 'Give a task a date and it will appear here, grouped by day.'
                : 'Add a small task and get started.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
