import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../habits/domain/habit_outcome_calculator.dart';
import '../../../habits/domain/models/habit.dart';
import '../../../habits/data/datasources/habit_progress_local_data_source.dart';
import '../../../habits/domain/models/habit_progress.dart';
import '../../../../core/utils/ordering.dart';
import '../../../habits/presentation/screens/habit_details_screen.dart';
import '../../domain/home_progress.dart';
import '../widgets/habits_section_header.dart';
import '../widgets/home_greeting.dart';
import '../widgets/home_habit_list.dart';
import '../widgets/home_habit_tile.dart';
import '../widgets/no_habits_card.dart';
import '../widgets/paused_habits_section.dart';
import '../widgets/today_progress_card.dart';

class HomeScreen extends StatefulWidget {
  final List<Habit> habits;
  final Future<void> Function(Habit habit)? onHabitUpdated;
  final Future<bool> Function(String id)? onHabitDeleted;
  final VoidCallback? onAddHabit;

  /// Called with every habit in its new order after a drag. When null, habits
  /// can't be reordered.
  final ValueChanged<List<Habit>>? onHabitsReordered;

  /// Swap in a fake for tests; defaults to the real database-backed source.
  final HabitProgressLocalDataSource? progressDataSource;

  /// Swap in a fake for tests; defaults to the device's clock.
  final DateTime Function() clock;

  const HomeScreen({
    super.key,
    required this.habits,
    this.onHabitUpdated,
    this.onHabitDeleted,
    this.onAddHabit,
    this.progressDataSource,
    this.onHabitsReordered,
    this.clock = DateTime.now,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late final HabitProgressLocalDataSource _progressDataSource =
      widget.progressDataSource ?? HabitProgressLocalDataSource();

  HomeProgress _progress = const HomeProgress.empty();
  int _progressRequestId = 0;

  /// Whether the Completed section is open. It starts collapsed.
  bool _completedExpanded = false;
  late String _habitConfigurationSignature;

  Timer? _midnightTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnightRefresh();
    _habitConfigurationSignature = _getHabitConfigurationSignature();
    _refreshProgressData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnightTimer?.cancel();
    super.dispose();
  }

  /// Timers don't reliably run while the app is in the background, so check
  /// again on return.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _handleTimePassed();
  }

  /// Covers an app left open overnight.
  void _scheduleMidnightRefresh() {
    _midnightTimer?.cancel();
    final now = widget.clock();
    final nextDay = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(
      nextDay.difference(now) + const Duration(seconds: 1),
      _handleTimePassed,
    );
  }

  void _handleTimePassed() {
    _scheduleMidnightRefresh();
    // Rebuild even on the same day, so the greeting stays right.
    setState(() {});
    if (_isProgressStale) _refreshProgressData();
  }

  /// Whether the loaded progress belongs to a day that is no longer today.
  bool get _isProgressStale => _progress.day != null && _progress.day != _today;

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

  DateTime get _today => _dateOnly(widget.clock());

  String _getHabitConfigurationSignature() =>
      widget.habits.map((habit) => habit.toMap().toString()).join('|');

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

  void _applyLoadedProgress(List<HabitProgress> history) {
    setState(() {
      _progress = HomeProgress.from(
        habits: widget.habits,
        history: history,
        today: _today,
      );
    });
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

  /// Whether the habit counts as done for today (drives strikethrough and
  /// the move-to-bottom ordering).
  bool _isHabitDone(Habit habit) =>
      HabitOutcomeCalculator.isDoneOn(habit, _today, _progress.history);

  /// Habits still to do today, in their original order.
  List<Habit> get _pendingHabits =>
      _todaysHabits.where((habit) => !_isHabitDone(habit)).toList();

  /// Habits finished today, in their original order.
  List<Habit> get _completedHabits =>
      _todaysHabits.where(_isHabitDone).toList();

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

  Widget _buildHabitTile(Habit habit, {Widget? dragHandle}) {
    final isDone = _isHabitDone(habit);
    final isCounter = habit.trackingType == TrackingType.counter;

    return HomeHabitTile(
      habit: habit,
      subtitle: _progress.subtitleFor(habit, isDone: isDone),
      isDone: isDone,
      displayCount: isCounter ? _progress.shownCount(habit) : 0,
      canDecrement: _progress.todayCount(habit.id) > 0,
      onTap: () => _openHabitDetails(habit),
      onToggle: () => _toggleCompletion(habit),
      onIncrement: () => _updateCounter(habit, 1),
      onDecrement: () => _updateCounter(habit, -1),
      dragHandle: dragHandle,
    );
  }

  Widget _buildTodayProgressCard() {
    return TodayProgressCard(
      completedHabits: _completedHabits.length,
      scheduledHabits: _todaysHabits.length,
      habits: widget.habits,
      progressHistory: _progress.history,
      today: _today,
    );
  }

  Future<void> _toggleCompletion(Habit habit) async {
    // The row still shows an earlier day, so reload instead of saving.
    if (_isProgressStale) return _refreshProgressData();

    final isNowCompleted = !_progress.isCompletedToday(habit.id);

    final progress = HabitProgress(
      habitId: habit.id,
      date: widget.clock(),
      isCompleted: isNowCompleted,
      count: _progress.todayCount(habit.id),
    );

    await _progressDataSource.saveProgress(progress);

    if (!mounted) return;
    await _refreshProgressData();
  }

  Future<void> _updateCounter(Habit habit, int change) async {
    // Never carry an earlier day's count into today.
    if (_isProgressStale) return _refreshProgressData();

    final currentCount = _progress.todayCount(habit.id);
    final newCount = (currentCount + change).clamp(0, 999999);

    final weeklyCount =
        _progress.weeklyCount(habit.id) - currentCount + newCount;

    final isCompleted =
        habit.counterGoal != null &&
        (habit.counterGoalPeriod == CounterGoalPeriod.daily
            ? newCount >= habit.counterGoal!
            : weeklyCount >= habit.counterGoal!);

    final progress = HabitProgress(
      habitId: habit.id,
      date: widget.clock(),
      isCompleted: isCompleted,
      count: newCount,
    );

    await _progressDataSource.saveProgress(progress);

    if (!mounted) return;
    await _refreshProgressData();
  }

  @override
  Widget build(BuildContext context) {
    final onReordered = widget.onHabitsReordered;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HomeGreeting(now: widget.clock(), streak: _progress.overallStreak),
            const SizedBox(height: 28),
            _buildTodayProgressCard(),
            const SizedBox(height: 28),
            HabitsSectionHeader(
              count: _todaysHabits.length,
              onAddHabit: widget.onAddHabit,
            ),
            const SizedBox(height: 16),
            if (_todaysHabits.isEmpty)
              NoHabitsCard(onAddHabit: widget.onAddHabit)
            else
              HomeHabitList(
                pending: _pendingHabits,
                completed: _completedHabits,
                completedExpanded: _completedExpanded,
                onToggleCompleted: () =>
                    setState(() => _completedExpanded = !_completedExpanded),
                onReorder: onReordered == null
                    ? null
                    : (ordered) => onReordered(
                        applySubsetOrder(
                          widget.habits,
                          ordered,
                          (habit) => habit.id,
                        ),
                      ),
                tileBuilder: (habit, dragHandle) =>
                    _buildHabitTile(habit, dragHandle: dragHandle),
              ),
            if (widget.habits.any((habit) => habit.isPaused)) ...[
              const SizedBox(height: 16),
              PausedHabitsSection(
                habits: [
                  for (final habit in widget.habits)
                    if (habit.isPaused) habit,
                ],
                onHabitTapped: _openHabitDetails,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
