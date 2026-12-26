import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/features/habits/domain/habit_detail_stats.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/habits/domain/models/habit_progress.dart';
import 'package:material_ui/material_ui.dart';

/// Created on a Sunday, so its first week is a full one.
Habit _habit({
  HabitScheduleType schedule = HabitScheduleType.everyDay,
  TrackingType tracking = TrackingType.completion,
  int? goal,
  CounterGoalPeriod period = CounterGoalPeriod.daily,
}) => Habit(
  id: 'a',
  name: 'Read',
  emoji: '',
  color: const Color(0xFF80CFA0),
  trackingType: tracking,
  scheduleType: schedule,
  counterGoal: goal,
  counterGoalPeriod: period,
  weeklyTarget: 2,
  createdAt: DateTime(2026, 12, 6),
);

HabitProgress _log(int day, {bool done = true, int count = 0}) => HabitProgress(
  habitId: 'a',
  date: DateTime(2026, 12, day),
  isCompleted: done,
  count: count,
);

HabitDetailStats _stats(Habit habit, List<HabitProgress> history) =>
    HabitDetailStats(
      habit: habit,
      history: history,
      // A Wednesday.
      now: () => DateTime(2026, 12, 23, 12),
    );

void main() {
  test('totals add up completions or counts', () {
    final completions = _stats(_habit(), [_log(7), _log(8, done: false)]);
    final counts = _stats(_habit(tracking: TrackingType.counter), [
      _log(7, count: 3),
      _log(8, count: 5),
    ]);

    expect(completions.totalCompletions(), 1);
    expect(counts.totalCompletions(), 8);
    expect(counts.highestDailyCount(), 5);
  });

  test('weekly streaks ignore the unfinished current week', () {
    final stats = _stats(_habit(schedule: HabitScheduleType.weeklyTarget), [
      _log(7),
      _log(8),
      _log(14),
      _log(15),
      _log(21),
    ]);

    expect(stats.usesWeeklyStreak(), true);
    expect(stats.currentStreak(), 2);
    expect(stats.bestStreak(), 2);
  });

  test('a weekly goal marks the days of a week that reached it', () {
    final stats = _stats(
      _habit(
        tracking: TrackingType.counter,
        goal: 10,
        period: CounterGoalPeriod.weekly,
      ),
      [_log(14, count: 4), _log(15, count: 6)],
    );

    expect(stats.isCompletedOn(DateTime(2026, 12, 16), null), true);
    expect(stats.isCompletedOn(DateTime(2026, 12, 9), null), false);
    expect(stats.weeklyCounterTotal(DateTime(2026, 12, 15), 1), 5);
  });

  test('days before creation or after today are never completed', () {
    final stats = _stats(_habit(), []);

    expect(stats.isCompletedOn(DateTime(2026, 12, 5), _log(5)), false);
    expect(stats.isCompletedOn(DateTime(2026, 12, 24), _log(24)), false);
    expect(stats.isCompletedOn(DateTime(2026, 12, 23), _log(23)), true);
  });
}
