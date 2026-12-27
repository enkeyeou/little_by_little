import '../../../core/utils/calendar_dates.dart';
import '../../../core/utils/day_labels.dart';
import '../../../core/utils/streak_math.dart';
import '../../habits/domain/habit_outcome_calculator.dart';
import '../../habits/domain/models/habit.dart';
import '../../habits/domain/models/habit_progress.dart';

/// What the Home screen shows about progress, worked out once per load.
class HomeProgress {
  /// The day this was loaded for, or null before the first load.
  final DateTime? day;

  /// Every log for the habits, used for streaks and "done" checks.
  final List<HabitProgress> history;

  final int overallStreak;

  final Map<String, HabitProgress> _today;
  final Map<String, int> _weeklyCounts;
  final Map<String, int> _weeklySessions;

  const HomeProgress.empty()
    : day = null,
      history = const [],
      overallStreak = 0,
      _today = const {},
      _weeklyCounts = const {},
      _weeklySessions = const {};

  HomeProgress._(
    this.day,
    this.history,
    this.overallStreak,
    this._today,
    this._weeklyCounts,
    this._weeklySessions,
  );

  factory HomeProgress.from({
    required List<Habit> habits,
    required List<HabitProgress> history,
    required DateTime today,
  }) {
    final todayProgress = <String, HabitProgress>{};
    final weeklyCounts = <String, int>{};
    final weeklySessions = <String, int>{};
    final habitsById = {for (final habit in habits) habit.id: habit};

    final weekStart = CalendarDates.startOfWeek(today);
    final weekEnd = addDays(weekStart, 6);

    for (final item in history) {
      final itemDate = _dateOnly(item.date);
      if (itemDate.isAfter(today)) continue;
      if (itemDate == today) todayProgress[item.habitId] = item;

      if (itemDate.isBefore(weekStart) || itemDate.isAfter(weekEnd)) continue;

      final habit = habitsById[item.habitId];
      if (habit == null ||
          itemDate.isBefore(_dateOnly(habit.createdAt)) ||
          !habit.isScheduledFor(item.date)) {
        continue;
      }

      weeklyCounts.update(
        item.habitId,
        (count) => count + item.count,
        ifAbsent: () => item.count,
      );
      if (HabitOutcomeCalculator.isSuccessful(habit, item)) {
        weeklySessions.update(
          item.habitId,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }
    }

    final calculator = HabitOutcomeCalculator(
      habits: habits,
      progress: history,
    );
    final firstDay = calculator.firstDay;
    final streak = firstDay == null
        ? 0
        : calculateOverallStreak(
            today: today,
            firstDay: firstDay,
            outcomeFor: calculator.outcomeFor,
          );

    return HomeProgress._(
      today,
      List.unmodifiable(history),
      streak,
      todayProgress,
      weeklyCounts,
      weeklySessions,
    );
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  bool isCompletedToday(String habitId) =>
      _today[habitId]?.isCompleted ?? false;

  int todayCount(String habitId) => _today[habitId]?.count ?? 0;

  int weeklyCount(String habitId) => _weeklyCounts[habitId] ?? 0;

  /// The number shown on a counter habit: this week's or today's.
  int shownCount(Habit habit) =>
      habit.counterGoalPeriod == CounterGoalPeriod.weekly
      ? weeklyCount(habit.id)
      : todayCount(habit.id);

  /// The line under a habit's name, or null when there's nothing to say.
  String? subtitleFor(Habit habit, {required bool isDone}) {
    final parts = <String>[];

    if (habit.trackingType == TrackingType.counter) {
      final isWeekly = habit.counterGoalPeriod == CounterGoalPeriod.weekly;
      final current = shownCount(habit);
      final unit = habit.counterUnit.trim();
      final goal = habit.counterGoal;
      final amount = goal == null ? '$current' : '$current / $goal';
      parts.add(
        '$amount${unit.isEmpty ? '' : ' $unit'}${isWeekly ? ' this week' : ''}',
      );
    } else if (isDone) {
      parts.add('Done today');
    }

    if (habit.scheduleType == HabitScheduleType.weeklyTarget) {
      parts.add(
        '${_weeklySessions[habit.id] ?? 0} / ${habit.weeklyTarget} this week',
      );
    }

    if (habit.description.isNotEmpty) parts.add(habit.description);

    return parts.isEmpty ? null : parts.join(' · ');
  }
}
