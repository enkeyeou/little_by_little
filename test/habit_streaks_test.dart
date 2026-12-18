import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/features/habits/domain/habit_outcome_calculator.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/habits/domain/models/habit_progress.dart';

void main() {
  // 2026-12-18 is a Friday.
  final today = DateTime(2026, 12, 18);

  Habit habit({
    HabitScheduleType schedule = HabitScheduleType.everyDay,
    Set<int> weekdays = const {},
    DateTime? createdAt,
  }) {
    return Habit(
      id: 'h1',
      name: 'Habit',
      emoji: '',
      color: const Color(0xFF80CFA0),
      trackingType: TrackingType.completion,
      scheduleType: schedule,
      selectedWeekdays: weekdays,
      createdAt: createdAt ?? DateTime(2026, 11, 1),
    );
  }

  HabitProgress doneOn(DateTime day) =>
      HabitProgress(habitId: 'h1', date: day, isCompleted: true);

  /// A calculator for one habit with the given days completed.
  HabitOutcomeCalculator calc(Habit h, List<DateTime> doneDays) {
    return HabitOutcomeCalculator(
      habits: [h],
      progress: [for (final day in doneDays) doneOn(day)],
    );
  }

  group('currentStreak', () {
    test('counts consecutive done days including today', () {
      final c = calc(habit(), [
        DateTime(2026, 12, 18),
        DateTime(2026, 12, 17),
        DateTime(2026, 12, 16),
      ]);
      expect(c.currentStreak(today: today), 3);
    });

    test('an unfinished today does not reset the streak', () {
      final c = calc(habit(), [DateTime(2026, 12, 17), DateTime(2026, 12, 16)]);
      expect(c.currentStreak(today: today), 2);
    });

    test('a missed earlier day ends the streak', () {
      final c = calc(habit(), [DateTime(2026, 12, 18), DateTime(2026, 12, 16)]);
      expect(c.currentStreak(today: today), 1);
    });

    test('days the habit is not scheduled are skipped', () {
      // Mon, Wed, Fri only. Done Fri 18, Wed 16, Mon 14: a 3-run.
      final c = calc(
        habit(schedule: HabitScheduleType.selectedDays, weekdays: {1, 3, 5}),
        [
          DateTime(2026, 12, 18),
          DateTime(2026, 12, 16),
          DateTime(2026, 12, 14),
        ],
      );
      expect(c.currentStreak(today: today), 3);
    });

    test('is zero for a brand new habit with nothing done', () {
      final c = calc(habit(createdAt: today), []);
      expect(c.currentStreak(today: today), 0);
    });

    test('is zero for weekly-target habits, which use weekly streaks', () {
      final c = calc(habit(schedule: HabitScheduleType.weeklyTarget), [today]);
      expect(c.currentStreak(today: today), 0);
    });
  });

  group('bestStreak', () {
    test('finds the longest run, not the current one', () {
      final c = calc(habit(createdAt: DateTime(2026, 12, 1)), [
        DateTime(2026, 12, 3),
        DateTime(2026, 12, 4),
        DateTime(2026, 12, 5),
        DateTime(2026, 12, 6),
        DateTime(2026, 12, 17),
      ]);
      expect(c.bestStreak(today: today), 4);
    });

    test('an unfinished today does not count against it', () {
      final c = calc(habit(createdAt: DateTime(2026, 12, 14)), [
        DateTime(2026, 12, 14),
        DateTime(2026, 12, 15),
        DateTime(2026, 12, 16),
        DateTime(2026, 12, 17),
      ]);
      expect(c.bestStreak(today: today), 4);
    });

    test('is zero when nothing was ever done', () {
      final c = calc(habit(), []);
      expect(c.bestStreak(today: today), 0);
    });
  });
}
