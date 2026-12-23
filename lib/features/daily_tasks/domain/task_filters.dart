import 'models/daily_task.dart';

/// Keeps the tasks that have at least one of the [selectedTagIds].
///
/// With nothing selected every task is kept, so "no filter" shows everything.
List<DailyTask> filterTasksByTags(
  Iterable<DailyTask> tasks,
  Set<String> selectedTagIds,
) {
  if (selectedTagIds.isEmpty) return tasks.toList();

  return tasks
      .where((task) => task.tagIds.any(selectedTagIds.contains))
      .toList();
}
