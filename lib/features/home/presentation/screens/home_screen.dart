import 'dart:async';

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../habits/domain/habit_outcome_calculator.dart';
import '../../../habits/domain/models/habit.dart';
import '../../../habits/data/datasources/habit_progress_local_data_source.dart';
import '../../../habits/domain/models/habit_progress.dart';
import '../../../../core/utils/calendar_dates.dart';
import '../../../../core/utils/day_labels.dart';
import '../../../../core/utils/greeting.dart';
import '../../../../core/utils/ordering.dart';
import '../../../../core/utils/streak_math.dart';
import '../../../../core/widgets/drag_handle.dart';
import '../../../habits/presentation/screens/habit_details_screen.dart';
import '../widgets/completed_habits_header.dart';
import '../widgets/home_habit_tile.dart';
import '../widgets/streak_chip.dart';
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

  final Map<String, HabitProgress> _todayProgress = {};
  final List<HabitProgress> _activityProgress = [];
  final Map<String, int> _weeklyCounts = {};
  final Map<String, int> _weeklyTargetCounts = {};
  int _progressRequestId = 0;
  int _overallStreak = 0;

  /// Whether the Completed section is open. It starts collapsed.
  bool _completedExpanded = false;
  late String _habitConfigurationSignature;

  /// The habit being dragged, where it is, and the order it would drop into.
  String? _draggedId;
  double _draggedTop = 0;
  List<String> _draggedOrder = [];

  /// The day the loaded progress belongs to, or null before the first load.
  DateTime? _loadedDay;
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
  bool get _isProgressStale => _loadedDay != null && _loadedDay != _today;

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
      _loadedDay = _today;
      _todayProgress.clear();
      _weeklyCounts.clear();
      _weeklyTargetCounts.clear();
      _activityProgress
        ..clear()
        ..addAll(activityProgress);

      final weekStart = _getWeekStart(_today);
      final weekEnd = addDays(weekStart, 6);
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

  int _computeOverallStreak() {
    final calculator = HabitOutcomeCalculator(
      habits: widget.habits,
      progress: _activityProgress,
    );
    final firstDay = calculator.firstDay;
    if (firstDay == null) return 0;

    return calculateOverallStreak(
      today: _today,
      firstDay: firstDay,
      outcomeFor: calculator.outcomeFor,
    );
  }

  Habit? _habitById(String habitId) {
    for (final habit in widget.habits) {
      if (habit.id == habitId) return habit;
    }
    return null;
  }

  bool _isSuccessfulSession(Habit habit, HabitProgress? progress) =>
      HabitOutcomeCalculator.isSuccessful(habit, progress);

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

  /// Habits still to do today, in their original order.
  List<Habit> get _pendingHabits =>
      _todaysHabits.where((habit) => !_isHabitDone(habit)).toList();

  /// Habits finished today, in their original order.
  List<Habit> get _completedHabits =>
      _todaysHabits.where(_isHabitDone).toList();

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
  static const double _tileStride = HomeHabitTile.height + _tileGap;
  static const double _completedHeaderHeight = 52;
  static const double _completedHeaderGap = 8;

  /// Rows are fixed-height and absolutely positioned, so when a habit is
  /// completed it slides down into the Completed section while the others
  /// slide up. The section starts collapsed; its rows then fade out instead of
  /// taking up space.
  Widget _buildHabitList() {
    final pending = _inDragOrder(_pendingHabits);
    final completed = _completedHabits;
    final hasCompleted = completed.isNotEmpty;

    const stride = _tileStride;
    final canReorder = widget.onHabitsReordered != null && pending.length > 1;
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 380);

    final headerTop = pending.length * stride;
    final completedTop =
        headerTop + _completedHeaderHeight + _completedHeaderGap;

    final double height;
    if (!hasCompleted) {
      height = pending.length * stride - _tileGap;
    } else if (_completedExpanded) {
      height = completedTop + completed.length * stride - _tileGap;
    } else {
      height = headerTop + _completedHeaderHeight;
    }

    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeInOutCubic,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < pending.length; i++)
            if (pending[i].id != _draggedId)
              _positionedTile(
                pending[i],
                top: i * stride,
                visible: true,
                duration: duration,
                dragHandle: canReorder ? _buildDragHandle(pending, i) : null,
              ),
          if (hasCompleted)
            AnimatedPositioned(
              key: const ValueKey('completed-header'),
              duration: duration,
              curve: Curves.easeInOutCubic,
              top: headerTop,
              left: 0,
              right: 0,
              height: _completedHeaderHeight,
              child: CompletedHabitsHeader(
                count: completed.length,
                expanded: _completedExpanded,
                onTap: () =>
                    setState(() => _completedExpanded = !_completedExpanded),
              ),
            ),
          for (var j = 0; j < completed.length; j++)
            _positionedTile(
              completed[j],
              top: completedTop + j * stride,
              visible: _completedExpanded,
              duration: duration,
            ),
          // Last, so the dragged row is drawn above the others. It follows the
          // finger, and glides into its slot when let go.
          for (var i = 0; i < pending.length; i++)
            if (pending[i].id == _draggedId)
              _positionedTile(
                pending[i],
                top: _draggedTop,
                visible: true,
                duration: Duration.zero,
                dragHandle: _buildDragHandle(pending, i),
              ),
        ],
      ),
    );
  }

  Widget _positionedTile(
    Habit habit, {
    required double top,
    required bool visible,
    required Duration duration,
    Widget? dragHandle,
  }) {
    return AnimatedPositioned(
      key: ValueKey(habit.id),
      duration: duration,
      curve: Curves.easeInOutCubic,
      top: top,
      left: 0,
      right: 0,
      height: HomeHabitTile.height,
      child: AnimatedOpacity(
        key: ValueKey('habit-visibility-${habit.id}'),
        duration: duration,
        opacity: visible ? 1 : 0,
        child: IgnorePointer(
          ignoring: !visible,
          child: ExcludeSemantics(
            excluding: !visible,
            child: _buildHabitTile(habit, dragHandle: dragHandle),
          ),
        ),
      ),
    );
  }

  /// [pending] in the order shown while a drag is in progress.
  List<Habit> _inDragOrder(List<Habit> pending) {
    if (_draggedId == null) return pending;

    final byId = {for (final habit in pending) habit.id: habit};
    return [for (final id in _draggedOrder) ?byId[id]];
  }

  void _startDrag(List<Habit> pending, int index) {
    setState(() {
      _draggedId = pending[index].id;
      _draggedTop = index * _tileStride;
      _draggedOrder = [for (final habit in pending) habit.id];
    });
  }

  void _updateDrag(double delta) {
    final id = _draggedId;
    if (id == null) return;

    final last = _draggedOrder.length - 1;
    setState(() {
      _draggedTop = (_draggedTop + delta).clamp(0.0, last * _tileStride);
      _draggedOrder
        ..remove(id)
        ..insert((_draggedTop / _tileStride).round(), id);
    });
  }

  void _endDrag() {
    if (_draggedId == null) return;

    final pending = _pendingHabits;
    final reordered = _inDragOrder(pending);
    setState(() => _draggedId = null);
    _commitOrder(pending, reordered);
  }

  void _moveHabit(List<Habit> pending, int from, int to) {
    final reordered = pending.toList();
    reordered.insert(to, reordered.removeAt(from));
    _commitOrder(pending, reordered);
  }

  /// Reports a new order, unless nothing moved.
  void _commitOrder(List<Habit> before, List<Habit> after) {
    final unchanged =
        before.map((habit) => habit.id).join('|') ==
        after.map((habit) => habit.id).join('|');
    if (unchanged) return;

    widget.onHabitsReordered?.call(
      applySubsetOrder(widget.habits, after, (habit) => habit.id),
    );
  }

  Widget _buildDragHandle(List<Habit> pending, int index) {
    final habit = pending[index];

    return Semantics(
      key: ValueKey('drag-habit-${habit.id}'),
      container: true,
      label: 'Reorder ${habit.name}',
      // Screen readers can't drag, so offer the same moves as actions.
      customSemanticsActions: {
        if (index > 0)
          const CustomSemanticsAction(label: 'Move up'): () =>
              _moveHabit(pending, index, index - 1),
        if (index < pending.length - 1)
          const CustomSemanticsAction(label: 'Move down'): () =>
              _moveHabit(pending, index, index + 1),
      },
      child: GestureDetector(
        excludeFromSemantics: true,
        dragStartBehavior: DragStartBehavior.down,
        onVerticalDragStart: (_) => _startDrag(pending, index),
        onVerticalDragUpdate: (details) => _updateDrag(details.delta.dy),
        onVerticalDragEnd: (_) => _endDrag(),
        onVerticalDragCancel: () {
          if (_draggedId != null) setState(() => _draggedId = null);
        },
        child: const DragHandle(),
      ),
    );
  }

  Widget _buildHabitTile(Habit habit, {Widget? dragHandle}) {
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
      dragHandle: dragHandle,
    );
  }

  Widget _buildTodayProgressCard() {
    return TodayProgressCard(
      completedHabits: _getTodaySuccessfulHabits(),
      scheduledHabits: _todaysHabits.length,
      habits: widget.habits,
      progressHistory: _activityProgress,
      today: _today,
    );
  }

  Future<void> _toggleCompletion(Habit habit) async {
    // The row still shows an earlier day, so reload instead of saving.
    if (_isProgressStale) return _refreshProgressData();

    final isNowCompleted = !_isCompleted(habit.id);

    final progress = HabitProgress(
      habitId: habit.id,
      date: widget.clock(),
      isCompleted: isNowCompleted,
      count: _todayProgress[habit.id]?.count ?? 0,
    );

    await _progressDataSource.saveProgress(progress);

    if (!mounted) return;
    await _refreshProgressData();
  }

  Future<void> _updateCounter(Habit habit, int change) async {
    // Never carry an earlier day's count into today.
    if (_isProgressStale) return _refreshProgressData();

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
                        greetingFor(widget.clock()),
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
                // The title and count scale down together if the line gets
                // tight, so the button never gets squeezed off a narrow screen.
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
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
                      ],
                    ),
                  ),
                ),
                if (widget.onAddHabit != null) ...[
                  const SizedBox(width: 12),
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
