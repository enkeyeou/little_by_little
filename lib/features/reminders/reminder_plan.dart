import '../habits/domain/models/habit.dart';

/// One notification to schedule.
class PlannedReminder {
  final String title;
  final DateTime when;

  const PlannedReminder({required this.title, required this.when});
}

/// The reminders due in the next [days] days, soonest first.
///
/// Each day is planned on its own, so reminders follow the habit's schedule and
/// stop while it is paused or archived. [limit] stays under the 64 pending
/// notifications that iOS allows.
List<PlannedReminder> planReminders(
  List<Habit> habits, {
  required DateTime now,
  int days = 14,
  int limit = 60,
}) {
  final planned = <PlannedReminder>[];

  for (var offset = 0; offset < days; offset++) {
    final date = DateTime(now.year, now.month, now.day + offset);

    for (final habit in habits) {
      final minutes = habit.reminderMinutes;
      if (minutes == null || !habit.hasReminder) continue;
      if (!habit.isScheduledFor(date)) continue;

      final when = DateTime(
        date.year,
        date.month,
        date.day,
        minutes ~/ 60,
        minutes % 60,
      );
      if (when.isAfter(now)) {
        planned.add(PlannedReminder(title: habit.name, when: when));
      }
    }
  }

  planned.sort((a, b) => a.when.compareTo(b.when));
  return planned.take(limit).toList();
}
