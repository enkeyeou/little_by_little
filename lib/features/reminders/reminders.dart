import '../habits/domain/models/habit.dart';

/// Keeps the phone's scheduled notifications in step with the habits.
abstract class Reminders {
  Future<void> sync(List<Habit> habits);
}

/// Does nothing; the default, so tests never touch the notification plugin.
class NoReminders implements Reminders {
  const NoReminders();

  @override
  Future<void> sync(List<Habit> habits) async {}
}
