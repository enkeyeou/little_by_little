import '../../../core/utils/day_labels.dart';
import 'models/daily_task.dart';

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

/// The backlog: incomplete tasks dated before [today], most overdue first.
///
/// Completed tasks, undated tasks, tasks for today, and tasks for future days
/// are left out.
/// Tasks on the same day are ordered pinned first, then by creation time.
List<DailyTask> overdueTasks(
  Iterable<DailyTask> tasks, {
  required DateTime today,
}) {
  final start = _dateOnly(today);

  // Undated tasks have no day to be late for, so they are never overdue.
  final overdue = tasks.where((task) {
    final date = task.date;
    return date != null && !task.isCompleted && _dateOnly(date).isBefore(start);
  }).toList();

  overdue.sort((a, b) {
    final byDate = _dateOnly(a.date!).compareTo(_dateOnly(b.date!));
    if (byDate != 0) return byDate;
    if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
    return a.createdAt.compareTo(b.createdAt);
  });

  return overdue;
}

/// How the backlog shows when a task was originally scheduled:
/// "Yesterday", or e.g. "Mon, Dec 14 · 4 days ago".
String describeOverdue(DateTime date, {required DateTime today}) {
  final days = daysBetween(date, today);
  if (days <= 1) return 'Yesterday';
  return '${describeDay(date, today: today)} · $days days ago';
}
