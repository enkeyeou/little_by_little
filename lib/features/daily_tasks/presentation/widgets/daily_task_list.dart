import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
import '../../domain/models/daily_task.dart';
import '../../domain/task_order.dart';
import 'completed_tasks_section.dart';
import 'daily_task_card.dart';
import 'reorderable_task_cards.dart';

class DailyTaskList extends StatelessWidget {
  final List<DailyTask> tasks;
  final ValueChanged<DailyTask> onTaskUpdated;
  final ValueChanged<DailyTask> onTaskTapped;

  /// When given, each card gets a delete button that asks first.
  final ValueChanged<String>? onTaskDeleted;

  /// Called with a dragged group in its new order.
  final ValueChanged<List<DailyTask>>? onReorder;

  const DailyTaskList({
    super.key,
    required this.tasks,
    required this.onTaskUpdated,
    required this.onTaskTapped,
    this.onTaskDeleted,
    this.onReorder,
  });

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) return const _DailyTaskEmptyState();

    final activeTasks = tasks.where((task) => !task.isCompleted).toList()
      ..sort(compareTasks);
    final completedTasks = tasks.where((task) => task.isCompleted).toList()
      ..sort(compareTasks);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (activeTasks.isNotEmpty) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'Your tasks',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.colors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${activeTasks.length} remaining',
                style: TextStyle(
                  color: context.colors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        if (activeTasks.isEmpty) ...[
          const SizedBox(height: 32),
          const _AllTasksCompletedCard(),
          const SizedBox(height: 28),
        ],
        ReorderableTaskCards(
          tasks: activeTasks,
          onTaskUpdated: onTaskUpdated,
          onTaskTapped: onTaskTapped,
          onTaskDeleted: onTaskDeleted,
          onReorder: onReorder,
        ),
        if (completedTasks.isNotEmpty) ...[
          const SizedBox(height: 12),
          CompletedTasksSection(
            count: completedTasks.length,
            children: [
              for (final task in completedTasks)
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
        ],
      ],
    );
  }
}

class _DailyTaskEmptyState extends StatelessWidget {
  const _DailyTaskEmptyState();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 300,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.checklist_rounded,
              color: context.colors.primary,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              'Nothing on your list yet.',
              style: TextStyle(
                color: context.colors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add a small task and get started.',
              style: TextStyle(color: context.colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllTasksCompletedCard extends StatelessWidget {
  const _AllTasksCompletedCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: context.colors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: context.colors.primary.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.check_circle_rounded,
            color: context.colors.primary,
            size: 42,
          ),
          SizedBox(height: 16),
          Text(
            'One day, one step at a time.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.colors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          Text(
            "You've completed everything on your list for today. "
            'Take a breath and give yourself credit for showing up.',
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
