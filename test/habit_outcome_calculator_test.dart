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
    TrackingType tracking = TrackingType.completion,
    int? goal,
    CounterGoalPeriod period = CounterGoalPeriod.daily,
    HabitScheduleType schedule = HabitScheduleType.everyDay,
    int weeklyTarget = 3,
    DateTime? createdAt,
  }) {
    return Habit(
      id: id,
      name: id,
      emoji: '',
      color: const Color(0xFF80CFA0),
      trackingType: tracking,
      counterGoal: goal,
      counterGoalPeriod: period,
      scheduleType: schedule,
      weeklyTarget: weeklyTarget,
      createdAt: createdAt ?? longAgo,
    );
  }

  HabitProgress log(
    String habitId,
    DateTime date, {
    bool completed = false,
    int count = 0,
  }) {
    return HabitProgress(
      habitId: habitId,
      date: date,
      isCompleted: completed,
      count: count,
    );
  }

  group('outcomeFor', () {
    test('counts due and met habits for a day', () {
      final calc = HabitOutcomeCalculator(
        habits: [
          habit(id: 'a'),
          habit(id: 'b'),
        ],
        progress: [log('a', today, completed: true)],
      );
      final outcome = calc.outcomeFor(today);
      expect(outcome.due, 2);
      expect(outcome.met, 1);
    });

    test('a counter habit is met only once it reaches its daily goal', () {
      final h = habit(tracking: TrackingType.counter, goal: 3);
      final below = HabitOutcomeCalculator(
        habits: [h],
        progress: [log('h1', today, count: 2)],
      );
      final reached = HabitOutcomeCalculator(
        habits: [h],
        progress: [log('h1', today, count: 3)],
      );
      expect(below.outcomeFor(today).met, 0);
      expect(reached.outcomeFor(today).met, 1);
    });

    test('a habit is not due before the day it was created', () {
      final calc = HabitOutcomeCalculator(
        habits: [habit(createdAt: DateTime(2026, 12, 10))],
        progress: const [],
      );
      expect(calc.outcomeFor(DateTime(2026, 12, 9)).due, 0);
      expect(calc.outcomeFor(DateTime(2026, 12, 10)).due, 1);
    });

    test('weekly-target habits are not part of daily outcomes', () {
      final calc = HabitOutcomeCalculator(
        habits: [habit(schedule: HabitScheduleType.weeklyTarget)],
        progress: [log('h1', today, completed: true)],
      );
      expect(calc.outcomeFor(today).due, 0);
      expect(calc.firstDay, null);
    });

    test('respects selected weekdays', () {
      // 2026-12-18 is a Friday (weekday 5).
      final calc = HabitOutcomeCalculator(
        habits: [
          habit(schedule: HabitScheduleType.selectedDays)
              .copyWithWeekdays({1, 3}),
        ],
        progress: const [],
      );
      expect(calc.outcomeFor(DateTime(2026, 12, 18)).due, 0);
      expect(calc.outcomeFor(DateTime(2026, 12, 16)).due, 1);
    });
  });

  group('firstDay', () {
    test('is the earliest creation date among daily habits', () {
      final calc = HabitOutcomeCalculator(
        habits: [
          habit(id: 'a', createdAt: DateTime(2026, 12, 5)),
          habit(id: 'b', createdAt: DateTime(2026, 12, 2, 15, 30)),
        ],
        progress: const [],
      );
      expect(calc.firstDay, DateTime(2026, 12, 2));
    });
  });

  group('statFor', () {
    test('computes days met out of days due over the range', () {
      final calc = HabitOutcomeCalculator(
        habits: [habit()],
        progress: [
          log('h1', DateTime(2026, 12, 17), completed: true),
          log('h1', DateTime(2026, 12, 16), completed: true),
          log('h1', DateTime(2026, 12, 15), completed: false),
        ],
      );
      final stat = calc.statFor(habit(), today: today, days: 7);
      expect(stat.hasRate, true);
      // Today is unfinished, so it is left out: 6 due days, 2 met.
      expect(stat.due, 6);
      expect(stat.met, 2);
    });

    test('counts today once it is done', () {
      final calc = HabitOutcomeCalculator(
        habits: [habit()],
        progress: [log('h1', today, completed: true)],
      );
      final stat = calc.statFor(habit(), today: today, days: 7);
      expect(stat.due, 7);
      expect(stat.met, 1);
    });

    test('only counts days since the habit was created', () {
      final h = habit(createdAt: DateTime(2026, 12, 16));
      final calc = HabitOutcomeCalculator(habits: [h], progress: const []);
      final stat = calc.statFor(h, today: today, days: 30);
      // 16th and 17th are due and missed; unfinished today is left out.
      expect(stat.due, 2);
      expect(stat.met, 0);
    });

    test('weekly-target habits report sessions instead of a rate', () {
      final h = habit(schedule: HabitScheduleType.weeklyTarget);
      final calc = HabitOutcomeCalculator(
        habits: [h],
        progress: [
          log('h1', DateTime(2026, 12, 14), completed: true),
          log('h1', DateTime(2026, 12, 16), completed: true),
          log('h1', DateTime(2026, 12, 17), completed: false),
        ],
      );
      final stat = calc.statFor(h, today: today, days: 7);
      expect(stat.hasRate, false);
      expect(stat.met, 2);
    });
  });
}

extension on Habit {
  Habit copyWithWeekdays(Set<int> weekdays) {
    return Habit(
      id: id,
      name: name,
      emoji: emoji,
      color: color,
      trackingType: trackingType,
      counterGoal: counterGoal,
      counterGoalPeriod: counterGoalPeriod,
      scheduleType: scheduleType,
      selectedWeekdays: weekdays,
      weeklyTarget: weeklyTarget,
      createdAt: createdAt,
    );
  }
}
