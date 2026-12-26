import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/drag_handle.dart';
import '../../domain/models/daily_task.dart';
import 'daily_task_card.dart';

/// One day's task cards, which can be dragged into a new order.
///
/// Pinned and unpinned tasks are separate groups, because pinned tasks always
/// stay on top. Completed tasks can't be dragged. [tasks] should already be
/// sorted.
class ReorderableTaskCards extends StatelessWidget {
  final List<DailyTask> tasks;
  final ValueChanged<DailyTask> onTaskUpdated;
  final ValueChanged<DailyTask> onTaskTapped;
  final ValueChanged<String>? onTaskDeleted;

  /// Called with a dragged group in its new order. When null, nothing can be
  /// dragged.
  final ValueChanged<List<DailyTask>>? onReorder;

  const ReorderableTaskCards({
    super.key,
    required this.tasks,
    required this.onTaskUpdated,
    required this.onTaskTapped,
    this.onTaskDeleted,
    this.onReorder,
  });

  Widget _card(DailyTask task, {Widget? dragHandle}) {
    return Padding(
      key: ValueKey(task.id),
      padding: const EdgeInsets.only(bottom: 12),
      child: DailyTaskCard(
        task: task,
        onTaskUpdated: onTaskUpdated,
        onTaskTapped: onTaskTapped,
        onTaskDeleted: onTaskDeleted,
        dragHandle: dragHandle,
      ),
    );
  }

  Widget _group(List<DailyTask> group) {
    final reorder = onReorder;
    // There is nothing to rearrange with fewer than two.
    if (reorder == null || group.length < 2) {
      return Column(children: [for (final task in group) _card(task)]);
    }

    return ReorderableListView.builder(
      // The list has a scroll position, which is saved in PageStorage. Without
      // its own key it shares the slot where a surrounding collapsible section
      // keeps a bool for open or closed, and reading that as an offset throws.
      key: PageStorageKey<String>(
        group.first.isPinned ? 'reorder-pinned' : 'reorder-unpinned',
      ),
      shrinkWrap: true,
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      clipBehavior: Clip.none,
      buildDefaultDragHandles: false,
      itemCount: group.length,
      proxyDecorator: (child, index, animation) => Material(
        type: MaterialType.transparency,
        child: ScaleTransition(
          scale: animation.drive(Tween<double>(begin: 1, end: 1.02)),
          child: child,
        ),
      ),
      onReorderItem: (oldIndex, newIndex) {
        if (oldIndex == newIndex) return;
        final reordered = group.toList();
        reordered.insert(newIndex, reordered.removeAt(oldIndex));
        reorder(reordered);
      },
      itemBuilder: (context, index) {
        final task = group[index];

        return _card(
          task,
          dragHandle: ReorderableDragStartListener(
            key: ValueKey('drag-task-${task.id}'),
            index: index,
            child: const DragHandle(),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = tasks.where((task) => !task.isCompleted).toList();
    final pinned = active.where((task) => task.isPinned).toList();
    final unpinned = active.where((task) => !task.isPinned).toList();

    return Column(
      children: [
        if (pinned.isNotEmpty) _group(pinned),
        if (unpinned.isNotEmpty) _group(unpinned),
        for (final task in tasks)
          if (task.isCompleted) _card(task),
      ],
    );
  }
}
