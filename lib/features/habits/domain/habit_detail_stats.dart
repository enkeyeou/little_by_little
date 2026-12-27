import '../../../core/utils/calendar_dates.dart';
import '../../../core/utils/day_labels.dart';
import 'habit_outcome_calculator.dart';
import 'models/habit.dart';
import 'models/habit_progress.dart';

/// The numbers behind the habit details screen: totals, streaks and which
/// calendar days count as completed.
class HabitDetailStats {
  final Habit habit;
  final List<HabitProgress> history;

  /// Swap in a fixed clock for tests.
  final DateTime Function() now;

  const HabitDetailStats({
    required this.habit,
    required this.history,
    this.now = DateTime.now,
  });

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  DateTime get _today => _dateOnly(now());

  DateTime get _createdDate => _dateOnly(habit.createdAt);

  /// The week's total if [selectedDate] were changed to [updatedCount].
  int weeklyCounterTotal(DateTime selectedDate, int updatedCount) {
    final selectedDay = _dateOnly(selectedDate);

    final weekStart = CalendarDates.startOfWeek(selectedDay);
    final weekEnd = addDays(weekStart, 6);

    int total = 0;

    for (final item in history) {
      if (item.habitId != habit.id) continue;

      final itemDate = _dateOnly(item.date);

      // We'll replace the selected date's old value with the edited value.
      if (itemDate == selectedDay) continue;

      // Only include records within the selected week.
      if (itemDate.isBefore(weekStart) ||
          itemDate.isAfter(weekEnd) ||
          itemDate.isAfter(_today)) {
        continue;
      }

      // Follow the existing habit scheduling rules.
      if (itemDate.isBefore(_createdDate) || !habit.isScheduledFor(itemDate)) {
        continue;
      }

      total += item.count;
    }

    // Include the newly edited value if the selected date is eligible.
    final isEligibleDate =
        !selectedDay.isBefore(_createdDate) &&
        !selectedDay.isAfter(_today) &&
        habit.isScheduledFor(selectedDay);

    if (isEligibleDate) {
      total += updatedCount;
    }

    return total;
  }

  int totalCompletions() {
    if (habit.trackingType == TrackingType.completion) {
      return history.where((progress) => progress.isCompleted).length;
    }

    return history.fold(0, (total, progress) => total + progress.count);
  }

  int highestDailyCount() {
    if (history.isEmpty) return 0;

    return history.fold(
      0,
      (highest, progress) =>
          progress.count > highest ? progress.count : highest,
    );
  }

  bool usesWeeklyStreak() => _isWeekly(habit);

  bool _isWeekly(Habit rules) {
    return !HabitOutcomeCalculator.countsTowardDailyStreak(rules);
  }

  bool _isProgressSuccessful(HabitProgress? progress) {
    if (progress == null) return false;
    final rules = habit.rulesOn(progress.date);

    if (rules.trackingType == TrackingType.completion) {
      return progress.isCompleted;
    }

    if (rules.counterGoalPeriod == CounterGoalPeriod.weekly) {
      return progress.isCompleted;
    }

    final goal = rules.counterGoal;
    return goal == null ? progress.count > 0 : progress.count >= goal;
  }

  bool _isWeeklyTargetSession(HabitProgress? progress) {
    if (progress == null) return false;
    final rules = habit.rulesOn(progress.date);

    if (rules.trackingType == TrackingType.completion) {
      return progress.isCompleted;
    }

    if (rules.counterGoalPeriod == CounterGoalPeriod.weekly) {
      return progress.count > 0;
    }

    final goal = rules.counterGoal;

    return goal == null ? progress.count > 0 : progress.count >= goal;
  }

  DateTime _getFirstFullWeekStart() {
    final createdWeek = CalendarDates.startOfWeek(habit.createdAt);

    if (habit.createdAt.weekday == DateTime.sunday) {
      return createdWeek;
    }

    return addDays(createdWeek, 7);
  }

  bool _isWeekSuccessful(DateTime weekStart) {
    final weekEnd = addDays(weekStart, 6);
    final today = now();
    final effectiveWeekEnd = today.isBefore(weekEnd)
        ? DateTime(today.year, today.month, today.day)
        : weekEnd;

    // A week with an edit in it follows the settings it ended with.
    final rules = habit.rulesOn(effectiveWeekEnd);

    final createdDate = DateTime(
      habit.createdAt.year,
      habit.createdAt.month,
      habit.createdAt.day,
    );

    final relevantProgress = history.where((progress) {
      final date = DateTime(
        progress.date.year,
        progress.date.month,
        progress.date.day,
      );

      return !date.isBefore(weekStart) &&
          !date.isAfter(effectiveWeekEnd) &&
          !date.isBefore(createdDate) &&
          habit.isScheduledFor(date) &&
          !weekStart.isBefore(_getFirstFullWeekStart());
    }).toList();

    // Before an edit made this a weekly habit, a week counts if every day that
    // was due got done.
    if (!_isWeekly(rules)) {
      if (weekStart.isBefore(_getFirstFullWeekStart())) return false;
      final due = [
        for (var i = 0; i < 7; i++)
          if (habit.isScheduledFor(addDays(weekStart, i)))
            addDays(weekStart, i),
      ];
      return due.isNotEmpty &&
          due.every(
            (day) => relevantProgress.any(
              (progress) =>
                  _dateOnly(progress.date) == day &&
                  HabitOutcomeCalculator.isSuccessful(habit, progress),
            ),
          );
    }

    if (rules.scheduleType == HabitScheduleType.weeklyTarget) {
      final successfulOccurrences = relevantProgress.where((progress) {
        if (rules.trackingType == TrackingType.completion) {
          return progress.isCompleted;
        }

        if (rules.counterGoalPeriod == CounterGoalPeriod.weekly) {
          return progress.count > 0;
        }

        final goal = rules.counterGoal;

        return goal == null ? progress.count > 0 : progress.count >= goal;
      }).length;

      final meetsWeeklyTarget = successfulOccurrences >= rules.weeklyTarget;

      if (rules.trackingType == TrackingType.counter &&
          rules.counterGoalPeriod == CounterGoalPeriod.weekly) {
        final totalCount = relevantProgress.fold<int>(
          0,
          (total, progress) => total + progress.count,
        );

        return meetsWeeklyTarget && totalCount >= (rules.counterGoal ?? 0);
      }

      return meetsWeeklyTarget;
    }

    final totalCount = relevantProgress.fold(
      0,
      (total, progress) => total + progress.count,
    );

    final goal = rules.counterGoal;

    return goal == null ? totalCount > 0 : totalCount >= goal;
  }

  /// A week with a pause in it doesn't break a weekly streak if it was missed.
  bool _isWeekExcused(DateTime weekStart) {
    return [for (var i = 0; i < 7; i++) addDays(weekStart, i)]
        .any(habit.isInactiveOn);
  }

  int currentStreak() {
    if (usesWeeklyStreak()) {
      final today = now();
      final currentWeek = CalendarDates.startOfWeek(today);
      final createdWeek = _getFirstFullWeekStart();

      int streak = 0;
      DateTime week = currentWeek;

      if (today.weekday != DateTime.saturday &&
          !_isWeekSuccessful(currentWeek)) {
        week = addDays(week, -7);
      }

      while (!week.isBefore(createdWeek)) {
        if (_isWeekSuccessful(week)) {
          streak++;
        } else if (!_isWeekExcused(week)) {
          break;
        }

        week = addDays(week, -7);
      }

      return streak;
    }

    return _dailyStreaks().currentStreak(today: now());
  }

  /// Daily-style habits use the shared calculator, so this screen agrees with
  /// Home and Insights, and an unfinished today doesn't reset the streak.
  HabitOutcomeCalculator _dailyStreaks() {
    return HabitOutcomeCalculator(habits: [habit], progress: history);
  }

  int bestStreak() {
    if (usesWeeklyStreak()) {
      final today = now();
      final createdWeek = _getFirstFullWeekStart();
      final currentWeek = CalendarDates.startOfWeek(today);

      int run = 0;
      int best = 0;

      DateTime week = createdWeek;

      while (!week.isAfter(currentWeek)) {
        final isCurrentWeek = week == currentWeek;

        // Ignore an unfinished current week.
        if (isCurrentWeek &&
            today.weekday != DateTime.saturday &&
            !_isWeekSuccessful(week)) {
          break;
        }

        if (_isWeekSuccessful(week)) {
          run++;

          if (run > best) {
            best = run;
          }
        } else if (!_isWeekExcused(week)) {
          run = 0;
        }

        week = addDays(week, 7);
      }

      return best;
    }

    return _dailyStreaks().bestStreak(today: now());
  }

  /// Whether the calendar marks [date] as completed.
  bool isCompletedOn(DateTime date, HabitProgress? progress) {
    final day = _dateOnly(date);
    if (day.isBefore(_createdDate) || day.isAfter(_today)) return false;

    final rules = habit.rulesOn(day);

    if (rules.scheduleType == HabitScheduleType.weeklyTarget) {
      return _isWeeklyTargetSession(progress);
    }

    if (!habit.isScheduledFor(day)) return false;

    if (rules.trackingType == TrackingType.counter &&
        rules.counterGoalPeriod == CounterGoalPeriod.weekly) {
      final weekStart = CalendarDates.startOfWeek(day);
      final weekEnd = addDays(weekStart, 6);

      final weeklyTotal = history
          .where((item) {
            final itemDate = _dateOnly(item.date);

            return !itemDate.isBefore(weekStart) &&
                !itemDate.isAfter(weekEnd) &&
                !itemDate.isAfter(_today) &&
                !itemDate.isBefore(_createdDate) &&
                habit.isScheduledFor(itemDate);
          })
          .fold<int>(0, (total, item) => total + item.count);

      final goal = rules.counterGoal;
      return goal != null && weeklyTotal >= goal;
    }

    return _isProgressSuccessful(progress);
  }
}
