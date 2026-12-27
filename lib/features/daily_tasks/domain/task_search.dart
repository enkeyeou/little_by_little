import 'models/daily_task.dart';

/// Tasks whose title or description contains [query], ignoring case.
///
/// Undated tasks come first, then the latest dates.
List<DailyTask> searchTasks(Iterable<DailyTask> tasks, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return [];

  return tasks
      .where(
        (task) =>
            task.title.toLowerCase().contains(needle) ||
            task.description.toLowerCase().contains(needle),
      )
      .toList()
    ..sort((a, b) {
      final first = a.date;
      final second = b.date;
      if (first == null || second == null) {
        if (first == second) return 0;
        return first == null ? -1 : 1;
      }
      return second.compareTo(first);
    });
}
