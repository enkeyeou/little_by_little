import '../../../core/utils/ordering.dart';
import 'models/daily_task.dart';

/// The order of tasks within one day: pinned first, then the custom order,
/// then oldest first. Tasks that were never positioned go after those that were.
int compareTasks(DailyTask a, DailyTask b) {
  if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;

  final first = a.sortOrder;
  final second = b.sortOrder;
  if (first != second) {
    if (first == null) return 1;
    if (second == null) return -1;
    return first.compareTo(second);
  }

  return a.createdAt.compareTo(b.createdAt);
}

/// Applies a drag to a whole day.
///
/// [moved] is the dragged group in its new order. The result is every task on
/// that day, numbered with its new [DailyTask.sortOrder]. Pass unfiltered
/// [allTasks], so tasks hidden by a tag filter keep their places.
List<DailyTask> reorderDay(List<DailyTask> allTasks, List<DailyTask> moved) {
  if (moved.isEmpty) return const [];

  final date = moved.first.date;
  final day =
      allTasks.where((task) => DailyTask.isSameDay(task.date, date)).toList()
        ..sort(compareTasks);
  final ordered = applySubsetOrder(day, moved, (task) => task.id);

  return [
    for (var i = 0; i < ordered.length; i++) ordered[i].copyWith(sortOrder: i),
  ];
}
