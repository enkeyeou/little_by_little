import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/reminders/reminder_plan.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Monday, June 15, 2026, at noon.
  final now = DateTime(2026, 6, 15, 12);

  Habit habit({
    int? reminderMinutes = 18 * 60,
    HabitScheduleType schedule = HabitScheduleType.everyDay,
    Set<int> weekdays = const {},
  }) => Habit(
    id: '1',
    name: 'Run',
    emoji: '',
    color: const Color(0xFF80CFA0),
    trackingType: TrackingType.completion,
    scheduleType: schedule,
    selectedWeekdays: weekdays,
    createdAt: DateTime(2026, 6, 1),
    reminderMinutes: reminderMinutes,
  );

  test('plans each coming day at the chosen time', () {
    final planned = planReminders([habit()], now: now);

    expect(planned, hasLength(14));
    expect(planned.first.when, DateTime(2026, 6, 15, 18));
    expect(planned.first.title, 'Run');
  });

  test('skips a time that has already passed today', () {
    final planned = planReminders([habit(reminderMinutes: 8 * 60)], now: now);

    expect(planned.first.when, DateTime(2026, 6, 16, 8));
  });

  test('follows the schedule', () {
    final planned = planReminders([
      habit(
        schedule: HabitScheduleType.selectedDays,
        weekdays: {DateTime.friday},
      ),
    ], now: now);

    expect(planned.map((reminder) => reminder.when.day), [19, 26]);
  });

  test('plans nothing when off or paused', () {
    expect(planReminders([habit(reminderMinutes: null)], now: now), isEmpty);
    expect(planReminders([habit(reminderMinutes: -1)], now: now), isEmpty);
    expect(planReminders([habit().pause(today: now)], now: now), isEmpty);
  });

  test('stays within the limit', () {
    final planned = planReminders(List.filled(10, habit()), now: now);

    expect(planned, hasLength(60));
  });

  test('the time is saved with the habit', () {
    expect(Habit.fromMap(habit().toMap()).reminderMinutes, 18 * 60);
  });
}
