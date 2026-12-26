import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/features/habits/domain/habit_detail_stats.dart';
import 'package:little_by_little/features/habits/domain/habit_outcome_calculator.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/habits/domain/models/habit_progress.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Monday, June 15, 2026.
  final today = DateTime(2026, 6, 15);
  final yesterday = DateTime(2026, 6, 14);

  Habit habit({
    int? goal = 5,
    HabitScheduleType schedule = HabitScheduleType.everyDay,
    Set<int> weekdays = const {},
    DateTime? createdAt,
  }) => Habit(
    id: '1',
    name: 'Water',
    emoji: '',
    color: const Color(0xFF80CFA0),
    trackingType: TrackingType.counter,
    counterGoal: goal,
    scheduleType: schedule,
    selectedWeekdays: weekdays,
    createdAt: createdAt ?? DateTime(2026, 6, 1),
  );

  HabitProgress logged(DateTime date, int count) =>
      HabitProgress(habitId: '1', date: date, isCompleted: false, count: count);

  test('a new goal applies from today, not to past days', () {
    final edited = habit(goal: 10).keepingHistoryOf(habit(), today: today);

    expect(
      HabitOutcomeCalculator.isSuccessful(edited, logged(yesterday, 5)),
      isTrue,
    );
    expect(
      HabitOutcomeCalculator.isSuccessful(edited, logged(today, 5)),
      isFalse,
    );
  });

  test('a new goal keeps the earlier streak', () {
    final edited = habit(goal: 10).keepingHistoryOf(habit(), today: today);
    final stats = HabitDetailStats(
      habit: edited,
      history: [logged(DateTime(2026, 6, 13), 5), logged(yesterday, 5)],
      now: () => today,
    );

    expect(stats.currentStreak(), 2);
  });

  test('a new schedule applies from today', () {
    final edited = habit(
      schedule: HabitScheduleType.selectedDays,
      weekdays: {DateTime.friday},
    ).keepingHistoryOf(habit(), today: today);

    expect(edited.isScheduledFor(yesterday), isTrue);
    expect(edited.isScheduledFor(today), isFalse);
  });

  test('survives saving and reading back', () {
    final edited = habit(goal: 10).keepingHistoryOf(habit(), today: today);
    final restored = Habit.fromMap(edited.toMap());

    expect(restored.rulesOn(yesterday).counterGoal, 5);
    expect(restored.rulesOn(today).counterGoal, 10);
  });

  test('a second edit on the same day keeps the first record', () {
    final first = habit(goal: 10).keepingHistoryOf(habit(), today: today);
    final second = habit(goal: 20).keepingHistoryOf(first, today: today);

    expect(second.pastRules, hasLength(1));
    expect(second.rulesOn(yesterday).counterGoal, 5);
  });

  test('records nothing when the rules did not change', () {
    final edited = habit().keepingHistoryOf(habit(), today: today);

    expect(edited.pastRules, isEmpty);
  });

  test('records nothing for a habit created today', () {
    final edited = habit(
      goal: 10,
      createdAt: today,
    ).keepingHistoryOf(habit(createdAt: today), today: today);

    expect(edited.pastRules, isEmpty);
  });
}
