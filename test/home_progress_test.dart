import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/habits/domain/models/habit_progress.dart';
import 'package:little_by_little/features/home/domain/home_progress.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Wednesday, June 17, 2026. Its week started on Sunday the 14th.
  final today = DateTime(2026, 6, 17);

  final water = Habit(
    id: 'water',
    name: 'Water',
    emoji: '',
    color: const Color(0xFF80CFA0),
    trackingType: TrackingType.counter,
    counterGoal: 20,
    counterUnit: 'glasses',
    counterGoalPeriod: CounterGoalPeriod.weekly,
    scheduleType: HabitScheduleType.everyDay,
    createdAt: DateTime(2026, 6, 1),
  );

  HabitProgress logged(int day, int count) => HabitProgress(
    habitId: 'water',
    date: DateTime(2026, 6, day),
    count: count,
  );

  test('adds up this week only, up to today', () {
    final progress = HomeProgress.from(
      habits: [water],
      // Last week, this week, today and tomorrow.
      history: [logged(13, 9), logged(15, 4), logged(17, 3), logged(18, 7)],
      today: today,
    );

    expect(progress.todayCount('water'), 3);
    expect(progress.weeklyCount('water'), 7);
    expect(
      progress.subtitleFor(water, isDone: false),
      '7 / 20 glasses this week',
    );
  });

  test('starts empty', () {
    const progress = HomeProgress.empty();

    expect(progress.day, isNull);
    expect(progress.overallStreak, 0);
    expect(progress.todayCount('water'), 0);
  });
}
