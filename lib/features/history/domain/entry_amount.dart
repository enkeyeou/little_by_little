import '../../habits/domain/models/habit.dart';

/// Short text for what a counter habit logged on a day, like "5 / 8 glasses".
///
/// Returns null for habits that aren't counters, or when nothing was logged.
String? describeEntryAmount(Habit habit, int count) {
  if (habit.trackingType != TrackingType.counter || count <= 0) return null;

  final unit = habit.counterUnit.trim();
  final suffix = unit.isEmpty ? '' : ' $unit';
  final goal = habit.counterGoal;
  final hasDailyGoal =
      goal != null && habit.counterGoalPeriod == CounterGoalPeriod.daily;

  return hasDailyGoal ? '$count / $goal$suffix' : '$count$suffix';
}
