import '../../../core/utils/day_labels.dart';
import 'models/daily_task.dart';

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

/// Where a date sits relative to today, for styling the List View headers.
enum TaskSectionKind { today, tomorrow, upcoming, past }

/// One date's tasks in the List View.
class TaskSection {
  final DateTime date;
  final TaskSectionKind kind;
  final String label;

  /// Days from today: 0 for today, 1 for tomorrow, -1 for yesterday, and so on.
  final int daysFromToday;

  final List<DailyTask> tasks;

  const TaskSection({
    required this.date,
    required this.kind,
    required this.label,
    required this.daysFromToday,
    required this.tasks,
  });

  int get remaining => tasks.where((task) => !task.isCompleted).length;
}

/// "Today", "Tomorrow", "Yesterday", or a date like "Sat, Dec 19".
String describeTaskDay(DateTime date, {required DateTime today}) {
  if (daysBetween(today, date) == 1) return 'Tomorrow';
  return describeDay(date, today: today);
}

/// Active tasks first (pinned first, then oldest first), then completed ones.
int _compareWithinDay(DailyTask a, DailyTask b) {
  if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
  if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
  return a.createdAt.compareTo(b.createdAt);
}

/// Groups dated tasks into the List View's sections.
///
/// Order: today, tomorrow, then later dates soonest first, then past dates
/// with the most recent first. Completed tasks stay under their own date.
/// Undated tasks are left out (see [undatedTasks]); empty days have no section.
List<TaskSection> buildTaskSections(
  Iterable<DailyTask> tasks, {
  required DateTime today,
}) {
  final byDay = <DateTime, List<DailyTask>>{};
  for (final task in tasks) {
    final date = task.date;
    if (date == null) continue;
    (byDay[_dateOnly(date)] ??= []).add(task);
  }

  final todayOnly = _dateOnly(today);
  final days = byDay.keys.toList();

  final upcoming =
      days.where((day) => daysBetween(todayOnly, day) >= 0).toList()
        ..sort((a, b) => a.compareTo(b));
  final past = days.where((day) => daysBetween(todayOnly, day) < 0).toList()
    ..sort((a, b) => b.compareTo(a));

  return [
    for (final day in [...upcoming, ...past])
      TaskSection(
        date: day,
        kind: _kindFor(daysBetween(todayOnly, day)),
        label: describeTaskDay(day, today: todayOnly),
        daysFromToday: daysBetween(todayOnly, day),
        tasks: byDay[day]!.toList()..sort(_compareWithinDay),
      ),
  ];
}

TaskSectionKind _kindFor(int daysFromToday) {
  if (daysFromToday == 0) return TaskSectionKind.today;
  if (daysFromToday == 1) return TaskSectionKind.tomorrow;
  return daysFromToday > 1 ? TaskSectionKind.upcoming : TaskSectionKind.past;
}

/// Tasks with no date, active ones first.
List<DailyTask> undatedTasks(Iterable<DailyTask> tasks) {
  return tasks.where((task) => task.date == null).toList()
    ..sort(_compareWithinDay);
}
