import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/history/domain/entry_amount.dart';

void main() {
  Habit counter({
    int? goal,
    String unit = '',
    CounterGoalPeriod period = CounterGoalPeriod.daily,
  }) {
    return Habit(
      id: 'c',
      name: 'Counter',
      emoji: '',
      color: const Color(0xFF80CFA0),
      trackingType: TrackingType.counter,
      counterGoal: goal,
      counterUnit: unit,
      counterGoalPeriod: period,
      scheduleType: HabitScheduleType.everyDay,
      createdAt: DateTime(2026, 11, 1),
    );
  }

  final completion = Habit(
    id: 'x',
    name: 'Completion',
    emoji: '',
    color: const Color(0xFF80CFA0),
    trackingType: TrackingType.completion,
    scheduleType: HabitScheduleType.everyDay,
    createdAt: DateTime(2026, 11, 1),
  );

  group('describeEntryAmount', () {
    test('shows progress toward a daily goal with the unit', () {
      expect(
        describeEntryAmount(counter(goal: 8, unit: 'glasses'), 5),
        '5 / 8 glasses',
      );
    });

    test('shows just the count when there is no goal', () {
      expect(describeEntryAmount(counter(unit: 'pages'), 12), '12 pages');
    });

    test('omits the unit when there is none', () {
      expect(describeEntryAmount(counter(goal: 3), 2), '2 / 3');
    });

    test('weekly goals show only that day\'s count', () {
      expect(
        describeEntryAmount(
          counter(goal: 50, unit: 'km', period: CounterGoalPeriod.weekly),
          10,
        ),
        '10 km',
      );
    });

    test('is null when nothing was logged', () {
      expect(describeEntryAmount(counter(goal: 8, unit: 'glasses'), 0), null);
    });

    test('is null for completion habits', () {
      expect(describeEntryAmount(completion, 3), null);
    });

    test('ignores surrounding spaces in the unit', () {
      expect(describeEntryAmount(counter(unit: '  reps '), 4), '4 reps');
    });
  });
}
