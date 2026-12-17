import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../habits/domain/models/habit.dart';
import '../../../habits/data/datasources/habit_progress_local_data_source.dart';
import '../../../habits/domain/models/habit_progress.dart';
import '../../../../core/utils/calendar_dates.dart';
import '../../../../core/utils/streak_math.dart';
import '../../../habits/presentation/screens/habit_details_screen.dart';
import '../widgets/home_habit_tile.dart';
import '../widgets/streak_chip.dart';
import '../widgets/today_progress_card.dart';

class HomeScreen extends StatefulWidget {
  final List<Habit> habits;
  final Future<void> Function(Habit habit)? onHabitUpdated;
  final Future<bool> Function(String id)? onHabitDeleted;
  final VoidCallback? onAddHabit;

  const HomeScreen({
    super.key,
    required this.habits,
    this.onHabitUpdated,
    this.onHabitDeleted,
    this.onAddHabit,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final HabitProgressLocalDataSource _progressDataSource =
      HabitProgressLocalDataSource();

  final Map<String, HabitProgress> _todayProgress = {};
  final List<HabitProgress> _activityProgress = [];
  final Map<String, int> _weeklyCounts = {};
  final Map<String, int> _weeklyTargetCounts = {};
  int _progressRequestId = 0;
  int _overallStreak = 0;
  late String _habitConfigurationSignature;

  @override
  void initState() {
    super.initState();
    _habitConfigurationSignature = _getHabitConfigurationSignature();
    _refreshProgressData();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final signature = _getHabitConfigurationSignature();
    if (signature == _habitConfigurationSignature) return;
    _habitConfigurationSignature = signature;
    _refreshProgressData();
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  DateTime get _today => _dateOnly(DateTime.now());

  String _getHabitConfigurationSignature() =>
      widget.habits.map((habit) => habit.toMap().toString()).join('|');

  DateTime _getWeekStart(DateTime date) {
    return CalendarDates.startOfWeek(date);
  }

  Future<void> _refreshProgressData() async {
    final requestId = ++_progressRequestId;
    final generation = _habitConfigurationSignature;
    final history = await _progressDataSource.getProgressForHabits(
      widget.habits.map((habit) => habit.id).toList(),
    );

    if (!mounted ||
        requestId != _progressRequestId ||
        generation != _habitConfigurationSignature) {
      return;
    }
    _applyLoadedProgress(history);
  }

  void _applyLoadedProgress(List<HabitProgress> activityProgress) {
    setState(() {
      _todayProgress.clear();
      _weeklyCounts.clear();
      _weeklyTargetCounts.clear();
      _activityProgress
        ..clear()
        ..addAll(activityProgress);

      final weekStart = _getWeekStart(_today);
      final weekEnd = weekStart.add(const Duration(days: 6));
      for (final item in activityProgress) {
        final itemDate = _dateOnly(item.date);
        if (itemDate.isAfter(_today)) continue;
        if (itemDate == _today) {
          _todayProgress[item.habitId] = item;
        }

        if (itemDate.isBefore(weekStart) || itemDate.isAfter(weekEnd)) {
          continue;
        }

        final habit = _habitById(item.habitId);
        if (habit == null ||
            itemDate.isBefore(_dateOnly(habit.createdAt)) ||
            !habit.isScheduledFor(item.date)) {
          continue;
        }

        _weeklyCounts.update(
          item.habitId,
          (count) => count + item.count,
          ifAbsent: () => item.count,
        );
        if (_isSuccessfulSession(habit, item)) {
          _weeklyTargetCounts.update(
            item.habitId,
            (count) => count + 1,
            ifAbsent: () => 1,
          );
        }
      }

      _overallStreak = _computeOverallStreak();
    });
  }

  /// Weekly-target and weekly-goal habits aren't due every day, so they
  /// don't take part in the overall daily streak.
  bool _countsTowardOverallStreak(Habit habit) {
    if (habit.scheduleType == HabitScheduleType.weeklyTarget) return false;
    return !(habit.trackingType == TrackingType.counter &&
        habit.counterGoalPeriod == CounterGoalPeriod.weekly);
  }

  int _computeOverallStreak() {
    final habits = widget.habits.where(_countsTowardOverallStreak).toList();
    if (habits.isEmpty) return 0;

    final progressByHabit = <String, Map<DateTime, HabitProgress>>{};
    for (final item in _activityProgress) {
      (progressByHabit[item.habitId] ??= {})[_dateOnly(item.date)] = item;
    }

    var firstDay = _dateOnly(habits.first.createdAt);
    for (final habit in habits) {
      final created = _dateOnly(habit.createdAt);
      if (created.isBefore(firstDay)) firstDay = created;
    }

    return calculateOverallStreak(
      today: _today,
      firstDay: firstDay,
      outcomeFor: (day) {
        var due = 0;
        var met = 0;
        for (final habit in habits) {
          if (day.isBefore(_dateOnly(habit.createdAt)) ||
              !habit.isScheduledFor(day)) {
            continue;
          }
          due++;
          if (_isSuccessfulSession(habit, progressByHabit[habit.id]?[day])) {
            met++;
          }
        }
        return DayOutcome(due: due, met: met);
      },
    );
  }

  Habit? _habitById(String habitId) {
    for (final habit in widget.habits) {
      if (habit.id == habitId) return habit;
    }
    return null;
  }

  bool _isSuccessfulSession(Habit habit, HabitProgress? progress) {
    if (progress == null) return false;
    if (habit.trackingType == TrackingType.completion) {
      return progress.isCompleted;
    }
    if (habit.counterGoalPeriod == CounterGoalPeriod.weekly) {
      return progress.count > 0;
    }
    final goal = habit.counterGoal;
    return goal == null ? progress.count > 0 : progress.count >= goal;
  }

  bool _isCompleted(String habitId) {
    return _todayProgress[habitId]?.isCompleted ?? false;
  }

  List<Habit> get _todaysHabits {
    return widget.habits
        .where(
          (habit) =>
              !_today.isBefore(_dateOnly(habit.createdAt)) &&
              habit.isScheduledFor(_today),
        )
        .toList();
  }

  int _getTodaySuccessfulHabits() {
    return _todaysHabits.where((habit) {
      return _isSuccessfulSession(habit, _todayProgress[habit.id]);
    }).length;
  }

  int _getTodayCount(String habitId) {
    return _todayProgress[habitId]?.count ?? 0;
  }

  bool _isCounterGoalReached(Habit habit) {
    if (habit.trackingType != TrackingType.counter ||
        habit.counterGoal == null) {
      return false;
    }

    final currentCount = habit.counterGoalPeriod == CounterGoalPeriod.daily
        ? _getTodayCount(habit.id)
        : _weeklyCounts[habit.id] ?? 0;

    return currentCount >= habit.counterGoal!;
  }

  /// Whether the habit counts as done for today (drives strikethrough and
  /// the move-to-bottom ordering).
  bool _isHabitDone(Habit habit) {
    if (habit.trackingType == TrackingType.counter) {
      if (habit.counterGoal == null) return _getTodayCount(habit.id) > 0;
      return _isCounterGoalReached(habit);
    }
    return _isCompleted(habit.id);
  }

  /// Unfinished habits first, finished ones last. Each group keeps its
  /// original relative order.
  List<Habit> get _orderedHabits {
    final habits = _todaysHabits;
    return [
      ...habits.where((habit) => !_isHabitDone(habit)),
      ...habits.where(_isHabitDone),
    ];
  }

  String? _subtitleFor(Habit habit, bool isDone) {
    final parts = <String>[];

    if (habit.trackingType == TrackingType.counter) {
      final isWeekly = habit.counterGoalPeriod == CounterGoalPeriod.weekly;
      final current = isWeekly
          ? _weeklyCounts[habit.id] ?? 0
          : _getTodayCount(habit.id);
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
        '${_weeklyTargetCounts[habit.id] ?? 0} / ${habit.weeklyTarget} this week',
      );
    }

    if (habit.description.isNotEmpty) parts.add(habit.description);

    return parts.isEmpty ? null : parts.join(' · ');
  }

  Future<void> _openHabitDetails(Habit habit) async {
    final updatedHabit = await Navigator.push<Habit>(
      context,
      MaterialPageRoute(
        builder: (context) => HabitDetailsScreen(
          habit: habit,
          onHabitDeleted: widget.onHabitDeleted,
        ),
      ),
    );

    if (updatedHabit != null) {
      await widget.onHabitUpdated?.call(updatedHabit);
    }

    if (!mounted) return;
    await _refreshProgressData();
  }

  static const double _tileGap = 12;

  /// Rows are fixed-height and absolutely positioned by index, so when a habit
  /// is completed it slides to the bottom while the others slide up.
  Widget _buildHabitList() {
    final ordered = _orderedHabits;
    const stride = HomeHabitTile.height + _tileGap;
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 380);

    return SizedBox(
      height: ordered.length * stride - _tileGap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < ordered.length; i++)
            AnimatedPositioned(
              key: ValueKey(ordered[i].id),
              duration: duration,
              curve: Curves.easeInOutCubic,
              top: i * stride,
              left: 0,
              right: 0,
              height: HomeHabitTile.height,
              child: _buildHabitTile(ordered[i]),
            ),
        ],
      ),
    );
  }

  Widget _buildHabitTile(Habit habit) {
    final isDone = _isHabitDone(habit);
    final isCounter = habit.trackingType == TrackingType.counter;
    final displayCount = habit.counterGoalPeriod == CounterGoalPeriod.weekly
        ? _weeklyCounts[habit.id] ?? 0
        : _getTodayCount(habit.id);

    return HomeHabitTile(
      habit: habit,
      subtitle: _subtitleFor(habit, isDone),
      isDone: isDone,
      displayCount: isCounter ? displayCount : 0,
      canDecrement: _getTodayCount(habit.id) > 0,
      onTap: () => _openHabitDetails(habit),
      onToggle: () => _toggleCompletion(habit),
      onIncrement: () => _updateCounter(habit, 1),
      onDecrement: () => _updateCounter(habit, -1),
    );
  }

  Widget _buildTodayProgressCard() {
    return TodayProgressCard(
      completedHabits: _getTodaySuccessfulHabits(),
      scheduledHabits: _todaysHabits.length,
      habits: widget.habits,
      progressHistory: _activityProgress,
    );
  }

  Future<void> _toggleCompletion(Habit habit) async {
    final isNowCompleted = !_isCompleted(habit.id);

    final progress = HabitProgress(
      habitId: habit.id,
      date: DateTime.now(),
      isCompleted: isNowCompleted,
      count: _todayProgress[habit.id]?.count ?? 0,
    );

    await _progressDataSource.saveProgress(progress);

    if (!mounted) return;
    await _refreshProgressData();
  }

  Future<void> _updateCounter(Habit habit, int change) async {
    final currentCount = _getTodayCount(habit.id);
    final newCount = (currentCount + change).clamp(0, 999999);

    final weeklyCount =
        (_weeklyCounts[habit.id] ?? 0) - currentCount + newCount;

    final isCompleted =
        habit.counterGoal != null &&
        (habit.counterGoalPeriod == CounterGoalPeriod.daily
            ? newCount >= habit.counterGoal!
            : weeklyCount >= habit.counterGoal!);

    final progress = HabitProgress(
      habitId: habit.id,
      date: DateTime.now(),
      isCompleted: isCompleted,
      count: newCount,
    );

    await _progressDataSource.saveProgress(progress);

    if (!mounted) return;
    await _refreshProgressData();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Greeting
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Good afternoon.',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Small steps still count.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (_overallStreak > 0)
                  StreakChip(days: _overallStreak)
                else
                  const Icon(
                    Icons.spa_outlined,
                    color: AppColors.primary,
                    size: 32,
                  ),
              ],
            ),

            const SizedBox(height: 28),

            _buildTodayProgressCard(),
            const SizedBox(height: 28),

            // Habits Section Header
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Your habits',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(width: 10),
                Text(
                  '${_todaysHabits.length} ${_todaysHabits.length == 1 ? 'habit' : 'habits'}',
                  maxLines: 1,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                if (widget.onAddHabit != null)
                  FilledButton.icon(
                    onPressed: widget.onAddHabit,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add habit'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.background,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 16),

            // Habits List or Empty State
            if (_todaysHabits.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.spa_outlined,
                      color: AppColors.primary,
                      size: 40,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Start small. Grow steadily.',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Your habits will appear here. Begin with one small thing you'd like to do consistently.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                    if (widget.onAddHabit != null) ...[
                      const SizedBox(height: 16),
                      TextButton.icon(
                        onPressed: widget.onAddHabit,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add your first habit'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              )
            else
              _buildHabitList(),
          ],
        ),
      ),
    );
  }
}