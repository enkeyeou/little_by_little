import '../../../core/utils/calendar_dates.dart';
import '../../../core/utils/streak_math.dart';
import 'models/habit.dart';
import 'models/habit_progress.dart';

/// How one habit performed over a date range.
class HabitRangeStat {
  final Habit habit;

  /// Days the habit was due in the range (only meaningful when [hasRate]).
  final int due;

  /// Days met (when [hasRate]) or successful sessions (when not).
  final int met;

  /// False for weekly-target and weekly-goal habits, which aren't due every
  /// day, so a per-day rate doesn't make sense for them.
  final bool hasRate;

  const HabitRangeStat({
    required this.habit,
    required this.due,
    required this.met,
    required this.hasRate,
  });

  double get rate => due == 0 ? 0 : met / due;
}

/// One habit's status on one day, for history views.
class HabitDayEntry {
  final Habit habit;

  /// True when the habit was due that day. False for weekly habits that
  /// aren't due on any particular day but were done on this one.
  final bool isDue;

  final bool isDone;

  /// The habit's settings on that day.
  Habit get rules => habit.rulesOn(date ?? DateTime.now());

  /// The day this entry is for.
  final DateTime? date;

  /// What was logged that day for counter habits (0 when nothing was logged).
  final int count;

  const HabitDayEntry({
    required this.habit,
    required this.isDue,
    required this.isDone,
    this.count = 0,
    this.date,
  });
}

/// Turns habits plus their logged progress into per-day outcomes.
///
/// Shared by the home screen (overall streak) and the insights screen so both
/// agree on what counts as a successful day.
class HabitOutcomeCalculator {
  final List<Habit> habits;
  final Map<String, Map<DateTime, HabitProgress>> _progressByHabit = {};
  late final List<Habit> _dailyHabits;

  HabitOutcomeCalculator({
    required Iterable<Habit> habits,
    required Iterable<HabitProgress> progress,
  }) : habits = List.unmodifiable(habits) {
    for (final item in progress) {
      (_progressByHabit[item.habitId] ??= {})[_dateOnly(item.date)] = item;
    }
    // Including habits that were daily before an edit.
    _dailyHabits = this.habits
        .where(
          (habit) =>
              countsTowardDailyStreak(habit) ||
              habit.pastRules.any(
                (past) => countsTowardDailyStreak(past.habit),
              ),
        )
        .toList();
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Whether a single logged session counts as a success for [habit].
  static bool isSuccessful(Habit habit, HabitProgress? progress) {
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

  /// Whether [habit] shows as done on [day] on the Home screen. The habit
  /// list, the progress ring and the calendar rings all use this.
  ///
  /// A counter habit with a weekly goal is done once that week's total, up to
  /// and including [day], reaches the goal. Anything else is judged by what was
  /// logged on [day] itself.
  static bool isDoneOn(
    Habit habit,
    DateTime day,
    Iterable<HabitProgress> progress,
  ) {
    final date = _dateOnly(day);
    final weekStart = CalendarDates.startOfWeek(date);
    final created = _dateOnly(habit.createdAt);
    final rules = habit.rulesOn(date);
    final weeklyGoal =
        rules.trackingType == TrackingType.counter &&
            rules.counterGoalPeriod == CounterGoalPeriod.weekly
        ? rules.counterGoal
        : null;

    HabitProgress? onDay;
    var weekTotal = 0;
    for (final item in progress) {
      if (item.habitId != habit.id) continue;

      final itemDate = _dateOnly(item.date);
      if (itemDate == date) onDay = item;

      if (!itemDate.isBefore(weekStart) &&
          !itemDate.isAfter(date) &&
          !itemDate.isBefore(created) &&
          habit.isScheduledFor(itemDate)) {
        weekTotal += item.count;
      }
    }

    if (weeklyGoal != null) return weekTotal >= weeklyGoal;
    return isSuccessful(habit, onDay);
  }

  /// Weekly-target and weekly-goal habits aren't due every day, so they don't
  /// take part in daily streaks or daily completion rates.
  static bool countsTowardDailyStreak(Habit habit) {
    if (habit.scheduleType == HabitScheduleType.weeklyTarget) return false;
    return !(habit.trackingType == TrackingType.counter &&
        habit.counterGoalPeriod == CounterGoalPeriod.weekly);
  }

  /// Earliest day any daily habit existed, or null if there are none.
  DateTime? get firstDay {
    DateTime? first;
    for (final habit in _dailyHabits) {
      final created = _dateOnly(habit.createdAt);
      if (first == null || created.isBefore(first)) first = created;
    }
    return first;
  }

  /// Earliest day any habit (daily or weekly) existed, or null if none.
  DateTime? get firstHabitDay {
    DateTime? first;
    for (final habit in habits) {
      final created = _dateOnly(habit.createdAt);
      if (first == null || created.isBefore(first)) first = created;
    }
    return first;
  }

  /// What happened with each habit on [day].
  ///
  /// Daily habits appear whenever they were due, done or not. Weekly habits
  /// appear only on days they were actually done.
  List<HabitDayEntry> entriesFor(DateTime day) {
    final date = _dateOnly(day);
    final entries = <HabitDayEntry>[];

    for (final habit in habits) {
      if (date.isBefore(_dateOnly(habit.createdAt))) continue;
      final progress = _progressByHabit[habit.id]?[date];
      final done = isSuccessful(habit, progress);
      final count = progress?.count ?? 0;

      if (countsTowardDailyStreak(habit.rulesOn(date))) {
        if (!habit.isScheduledFor(date)) continue;
        entries.add(
          HabitDayEntry(
            habit: habit,
            date: date,
            isDue: true,
            isDone: done,
            count: count,
          ),
        );
      } else if (done) {
        entries.add(
          HabitDayEntry(
            habit: habit,
            date: date,
            isDue: false,
            isDone: true,
            count: count,
          ),
        );
      }
    }

    return entries;
  }

  /// How many daily habits were due on [day] and how many were met.
  DayOutcome outcomeFor(DateTime day) {
    final date = _dateOnly(day);
    var due = 0;
    var met = 0;
    for (final habit in _dailyHabits) {
      if (date.isBefore(_dateOnly(habit.createdAt)) ||
          !countsTowardDailyStreak(habit.rulesOn(date)) ||
          !habit.isScheduledFor(date)) {
        continue;
      }
      due++;
      if (isSuccessful(habit, _progressByHabit[habit.id]?[date])) met++;
    }
    return DayOutcome(due: due, met: met);
  }

  /// Current run of fully-met days across the daily habits, using the gentle
  /// rule that an unfinished [today] doesn't reset it.
  int currentStreak({required DateTime today}) {
    final first = firstDay;
    if (first == null) return 0;
    return calculateOverallStreak(
      today: today,
      firstDay: first,
      outcomeFor: outcomeFor,
    );
  }

  /// Longest run of fully-met days across the daily habits.
  int bestStreak({required DateTime today}) {
    final first = firstDay;
    if (first == null) return 0;
    return calculateBestStreak(
      today: today,
      firstDay: first,
      outcomeFor: outcomeFor,
    );
  }

  /// Performance of one habit over the last [days] days ending [today].
  HabitRangeStat statFor(
    Habit habit, {
    required DateTime today,
    required int days,
  }) {
    final end = _dateOnly(today);
    final created = _dateOnly(habit.createdAt);
    final byDate =
        _progressByHabit[habit.id] ?? const <DateTime, HabitProgress>{};
    final daily = countsTowardDailyStreak(habit);

    var due = 0;
    var met = 0;
    for (var i = days - 1; i >= 0; i--) {
      final day = DateTime(end.year, end.month, end.day - i);
      if (day.isBefore(created)) continue;

      final ok = isSuccessful(habit, byDate[day]);
      if (daily) {
        if (!countsTowardDailyStreak(habit.rulesOn(day))) continue;
        if (!habit.isScheduledFor(day)) continue;
        // Gentle: today is still in progress, so only count it once done.
        if (day == end && !ok) continue;
        due++;
        if (ok) met++;
      } else if (ok) {
        met++;
      }
    }

    return HabitRangeStat(habit: habit, due: due, met: met, hasRate: daily);
  }
}
