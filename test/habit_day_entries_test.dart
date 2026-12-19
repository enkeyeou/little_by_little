import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/features/habits/domain/habit_outcome_calculator.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/habits/domain/models/habit_progress.dart';

void main() {
  final today = DateTime(2026, 12, 18);
  final longAgo = DateTime(2026, 11, 1);

  Habit habit({
    String id = 'h1',
    HabitScheduleType schedule = HabitScheduleType.everyDay,
    DateTime? createdAt,
  }) {
    return Habit(
      id: id,
      name: id,
      emoji: '',
      color: const Color(0xFF80CFA0),
      trackingType: TrackingType.completion,
      scheduleType: schedule,
      createdAt: createdAt ?? longAgo,
    );
  }

  HabitProgress done(String habitId, DateTime date) =>
      HabitProgress(habitId: habitId, date: date, isCompleted: true);

  group('entriesFor', () {
    test('lists daily habits as done or not done', () {
      final calc = HabitOutcomeCalculator(
        habits: [
          habit(id: 'a'),
          habit(id: 'b'),
        ],
        progress: [done('a', today)],
      );
      final entries = calc.entriesFor(today);
      expect(entries.length, 2);
      expect(entries[0].habit.id, 'a');
      expect(entries[0].isDue, true);
      expect(entries[0].isDone, true);
      expect(entries[1].habit.id, 'b');
      expect(entries[1].isDone, false);
    });

    test('leaves out habits that did not exist yet', () {
      final calc = HabitOutcomeCalculator(
        habits: [habit(createdAt: DateTime(2026, 12, 16))],
        progress: const [],
      );
      expect(calc.entriesFor(DateTime(2026, 12, 15)).length, 0);
      expect(calc.entriesFor(DateTime(2026, 12, 16)).length, 1);
    });

    test('weekly habits appear only on days they were done', () {
      final weekly = habit(schedule: HabitScheduleType.weeklyTarget);
      final calc = HabitOutcomeCalculator(
        habits: [weekly],
        progress: [done('h1', DateTime(2026, 12, 16))],
      );
      expect(calc.entriesFor(DateTime(2026, 12, 15)).length, 0);

      final entries = calc.entriesFor(DateTime(2026, 12, 16));
      expect(entries.length, 1);
      expect(entries[0].isDue, false);
      expect(entries[0].isDone, true);
    });
  });

  group('entry counts', () {
    test('carries the logged count for counter habits', () {
      final counter = Habit(
        id: 'c',
        name: 'c',
        emoji: '',
        color: const Color(0xFF80CFA0),
        trackingType: TrackingType.counter,
        counterGoal: 8,
        scheduleType: HabitScheduleType.everyDay,
        createdAt: longAgo,
      );
      final calc = HabitOutcomeCalculator(
        habits: [counter],
        progress: [HabitProgress(habitId: 'c', date: today, count: 5)],
      );
      final entry = calc.entriesFor(today).single;
      expect(entry.count, 5);
      expect(entry.isDone, false);
    });

    test('is zero when nothing was logged', () {
      final calc = HabitOutcomeCalculator(
        habits: [habit()],
        progress: const [],
      );
      expect(calc.entriesFor(today).single.count, 0);
    });
  });

  group('firstHabitDay', () {
    test('includes weekly habits, unlike firstDay', () {
      final calc = HabitOutcomeCalculator(
        habits: [
          habit(id: 'daily', createdAt: DateTime(2026, 12, 10)),
          habit(
            id: 'weekly',
            schedule: HabitScheduleType.weeklyTarget,
            createdAt: DateTime(2026, 12, 3, 9, 30),
          ),
        ],
        progress: const [],
      );
      expect(calc.firstHabitDay, DateTime(2026, 12, 3));
      expect(calc.firstDay, DateTime(2026, 12, 10));
    });

    test('is null with no habits', () {
      final calc = HabitOutcomeCalculator(habits: [], progress: const []);
      expect(calc.firstHabitDay, null);
    });
  });
}
