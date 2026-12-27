import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/widgets/load_error_view.dart';
import '../features/history/presentation/screens/history_screen.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/insights/presentation/screens/insights_screen.dart';
import '../features/habits/presentation/screens/add_habit_screen.dart';
import '../features/habits/domain/models/habit.dart';
import '../features/habits/data/datasources/habit_local_data_source.dart';
import '../features/daily_tasks/domain/models/daily_task.dart';
import '../features/daily_tasks/domain/models/tag.dart';
import '../features/daily_tasks/data/datasources/tag_local_data_source.dart';
import '../features/daily_tasks/presentation/screens/manage_tags_screen.dart';
import '../features/daily_tasks/data/datasources/daily_task_local_data_source.dart';
import '../features/daily_tasks/presentation/screens/daily_tasks_screen.dart';
import '../features/daily_tasks/presentation/screens/add_daily_task_screen.dart';
import 'widgets/app_navigation_bar.dart';

class AppShell extends StatefulWidget {
  /// Swap in fakes for tests; each defaults to the real database-backed source.
  final HabitLocalDataSource? habitDataSource;
  final DailyTaskLocalDataSource? dailyTaskDataSource;
  final TagLocalDataSource? tagDataSource;

  /// Swap in a fixed clock for tests.
  final DateTime Function() clock;

  const AppShell({
    super.key,
    this.clock = DateTime.now,
    this.habitDataSource,
    this.dailyTaskDataSource,
    this.tagDataSource,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  int _dataVersion = 0;
  final List<Habit> _habits = [];
  late final HabitLocalDataSource _habitDataSource =
      widget.habitDataSource ?? HabitLocalDataSource();
  final List<DailyTask> _dailyTasks = [];
  final List<DailyTask> _allDailyTasks = [];
  late final DailyTaskLocalDataSource _dailyTaskDataSource =
      widget.dailyTaskDataSource ?? DailyTaskLocalDataSource();
  late DateTime _selectedTaskDate = widget.clock();

  /// The day last seen, to notice when a new one starts.
  late DateTime _today;
  Timer? _midnightTimer;

  final List<Tag> _tags = [];
  late final TagLocalDataSource _tagDataSource =
      widget.tagDataSource ?? TagLocalDataSource();

  bool _habitsFailed = false;
  bool _tasksFailed = false;
  bool _tagsFailed = false;

  /// Lets a slow, outdated task load be ignored.
  int _tasksRequestId = 0;

  List<Widget> get _pages => [
    _habitPage(
      HomeScreen(
        key: ValueKey('home-$_dataVersion'),
        habits: _habits,
        onHabitUpdated: _updateHabit,
        onHabitDeleted: _deleteHabit,
        onAddHabit: _openAddHabitScreen,
        onHabitsReordered: _reorderHabits,
      ),
    ),
    _tasksPage(),
    _habitPage(InsightsScreen(habits: _habits, isActive: _selectedIndex == 2)),
    _habitPage(
      HistoryScreen(
        habits: _habits,
        isActive: _selectedIndex == 3,
        onHabitUpdated: _updateHabit,
        onHabitDeleted: _deleteHabit,
        onProgressChanged: _handleProgressChanged,
      ),
    ),
    SettingsScreen(
      onDataRestored: _reloadAllData,
      onManageTags: _openManageTags,
    ),
  ];

  /// [page], unless the habits it depends on couldn't be loaded.
  Widget _habitPage(Widget page) {
    if (!_habitsFailed) return page;

    return LoadErrorView(
      title: "Couldn't load your habits",
      onRetry: _loadHabits,
    );
  }

  Widget _tasksPage() {
    if (_tasksFailed) {
      return LoadErrorView(
        title: "Couldn't load your tasks",
        onRetry: () => _loadDailyTasks(_selectedTaskDate),
      );
    }

    // Tasks still work without tags, so only warn about those.
    return Column(
      children: [
        if (_tagsFailed)
          SafeArea(
            bottom: false,
            child: LoadErrorBanner(
              message: "Couldn't load your tags.",
              onRetry: _loadTags,
            ),
          ),
        Expanded(
          // Keeps the screen's state when the banner comes and goes.
          key: const ValueKey('tasks-screen'),
          child: MediaQuery.removePadding(
            context: context,
            removeTop: _tagsFailed,
            child: DailyTasksScreen(
              clock: widget.clock,
              tasks: _dailyTasks,
              allTasks: _allDailyTasks,
              selectedDate: _selectedTaskDate,
              onDateChanged: _selectTaskDate,
              onTaskTapped: _openEditTaskScreen,
              onTaskUpdated: _updateDailyTask,
              onTaskDeleted: _deleteDailyTask,
              tags: _tags,
              onManageTags: _openManageTags,
              onTasksReordered: _reorderDailyTasks,
            ),
          ),
        ),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _today = _currentDay;
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnightRefresh();
    _loadHabits();
    _loadDailyTasks(_selectedTaskDate);
    _loadTags();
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

  DateTime get _currentDay {
    final now = widget.clock();
    return DateTime(now.year, now.month, now.day);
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

  /// On a new day, moves Tasks on from "today" and rebuilds it, so the Backlog
  /// is current. A date the person picked themselves is kept.
  void _handleTimePassed() {
    _scheduleMidnightRefresh();

    final today = _currentDay;
    if (today == _today) return;

    final wasOnToday = DailyTask.isSameDay(_selectedTaskDate, _today);
    setState(() {
      _today = today;
      if (wasOnToday) _selectedTaskDate = today;
    });
    _loadDailyTasks(_selectedTaskDate);
  }

  void _logLoadError(String what, Object error, StackTrace stackTrace) {
    debugPrint('Failed to load $what: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  Future<void> _loadHabits() async {
    try {
      final savedHabits = await _habitDataSource.getAllHabits();
      if (!mounted) return;

      setState(() {
        _habits
          ..clear()
          ..addAll(savedHabits);
        _habitsFailed = false;
      });
    } catch (error, stackTrace) {
      _logLoadError('habits', error, stackTrace);
      if (!mounted) return;

      setState(() => _habitsFailed = true);
    }
  }

  /// Progress was edited from another tab; make Home re-read it.
  void _handleProgressChanged() {
    if (!mounted) return;
    setState(() => _dataVersion++);
  }

  /// Reloads everything from the database (used after restoring a backup).
  Future<void> _reloadAllData() async {
    await _loadHabits();
    if (!mounted) return;

    // A new key makes Home rebuild its state and re-read progress.
    setState(() => _dataVersion++);

    await _loadTags();
    await _loadDailyTasks(_selectedTaskDate);
  }

  Future<void> _openAddHabitScreen() async {
    final habit = await Navigator.push<Habit>(
      context,
      MaterialPageRoute(builder: (context) => const AddHabitScreen()),
    );

    if (habit == null) return;

    try {
      await _habitDataSource.insertHabit(habit);

      if (!mounted) return;

      setState(() {
        _habits.add(habit);
      });
    } catch (error, stackTrace) {
      debugPrint('Failed to save habit: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not save habit: $error')));
    }
  }

  Future<void> _selectTaskDate(DateTime date) async {
    setState(() {
      _selectedTaskDate = date;
    });
    await _loadDailyTasks(date);
  }

  Future<void> _addDailyTask(DailyTask task) async {
    try {
      await _dailyTaskDataSource.insertTask(task);

      if (!mounted) return;

      await _loadDailyTasks(_selectedTaskDate);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to add task. Please try again.')),
      );
    }
  }

  Future<void> _loadTags() async {
    try {
      final saved = await _tagDataSource.getAllTags();
      if (!mounted) return;

      setState(() {
        _tags
          ..clear()
          ..addAll(saved);
        _tagsFailed = false;
      });
    } catch (error, stackTrace) {
      _logLoadError('tags', error, stackTrace);
      if (!mounted) return;

      setState(() => _tagsFailed = true);
    }
  }

  /// Saves a new tag (from the task form) and returns it.
  Future<Tag?> _createTag(String name, Color color) async {
    final now = DateTime.now();
    final tag = Tag(
      id: now.microsecondsSinceEpoch.toString(),
      name: name,
      color: color,
      createdAt: now,
    );

    try {
      await _tagDataSource.insertTag(tag);
      if (!mounted) return tag;

      setState(() => _tags.add(tag));
      return tag;
    } catch (error) {
      if (!mounted) return null;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save the tag. Please try again.'),
        ),
      );
      return null;
    }
  }

  Future<void> _openManageTags() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (context) => const ManageTagsScreen()),
    );

    if (!mounted) return;
    // Deleting a tag also removes it from tasks, so reload those too.
    await _loadTags();
    await _loadDailyTasks(_selectedTaskDate);
  }

  Future<void> _openAddTaskScreen() async {
    final task = await Navigator.push<DailyTask>(
      context,
      MaterialPageRoute(
        builder: (context) => AddDailyTaskScreen(
          initialDate: _selectedTaskDate,
          onDelete: (_) {},
          tags: _tags,
          onCreateTag: _createTag,
        ),
      ),
    );

    if (task != null) {
      await _addDailyTask(task);
      _announceIfUndated(task);
    }
  }

  /// An undated task doesn't appear on the calendar, so say where it went.
  void _announceIfUndated(DailyTask task) {
    if (!mounted || !task.isUndated) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Saved in Undated tasks.')));
  }

  Future<void> _openEditTaskScreen(DailyTask existingTask) async {
    final updatedTask = await Navigator.push<DailyTask>(
      context,
      MaterialPageRoute(
        builder: (context) => AddDailyTaskScreen(
          initialDate: existingTask.date ?? _selectedTaskDate,
          task: existingTask,
          onDelete: _deleteDailyTask,
          tags: _tags,
          onCreateTag: _createTag,
        ),
      ),
    );

    if (updatedTask != null) {
      await _updateDailyTask(updatedTask);
      _announceIfUndated(updatedTask);
    }
  }

  Future<void> _updateDailyTask(DailyTask task) async {
    try {
      await _dailyTaskDataSource.updateTask(task);

      if (!mounted) return;

      await _loadDailyTasks(_selectedTaskDate);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to update task. Please try again.'),
        ),
      );
    }
  }

  Future<void> _reorderDailyTasks(List<DailyTask> dayTasks) async {
    final byId = {for (final task in dayTasks) task.id: task};

    // Show the new order straight away, so cards don't jump back while saving.
    setState(() {
      for (final list in [_dailyTasks, _allDailyTasks]) {
        for (var i = 0; i < list.length; i++) {
          list[i] = byId[list[i].id] ?? list[i];
        }
      }
    });

    try {
      await _dailyTaskDataSource.saveOrder([
        for (final task in dayTasks) task.id,
      ]);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save the new order. Please try again.'),
        ),
      );
      await _loadDailyTasks(_selectedTaskDate);
    }
  }

  /// Shows [message] with a few seconds to take the deletion back.
  void _offerUndo(String message, Future<void> Function() restore) {
    final messenger = ScaffoldMessenger.of(context);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 6),
          // A snackbar with an action would otherwise stay until dismissed.
          persist: false,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              try {
                await restore();
              } catch (error) {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Could not undo. Please try again.'),
                  ),
                );
              }
            },
          ),
        ),
      );
  }

  Future<void> _deleteDailyTask(String id) async {
    // Kept, with its tags and position, in case of Undo.
    final task = _allDailyTasks.where((task) => task.id == id).firstOrNull;

    try {
      await _dailyTaskDataSource.deleteTask(id);

      if (!mounted) return;
      if (task != null) {
        _offerUndo('Task deleted', () async {
          await _dailyTaskDataSource.insertTask(task);
          if (mounted) await _loadDailyTasks(_selectedTaskDate);
        });
      }
      await _loadDailyTasks(_selectedTaskDate);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to delete task. Please try again.'),
        ),
      );
    }
  }

  Future<void> _loadDailyTasks(DateTime date) async {
    final requestId = ++_tasksRequestId;

    try {
      final results = await Future.wait([
        _dailyTaskDataSource.getTasksForDate(date),
        _dailyTaskDataSource.getAllTasks(),
      ]);

      if (!mounted || requestId != _tasksRequestId) return;

      setState(() {
        _dailyTasks
          ..clear()
          ..addAll(results[0]);
        _allDailyTasks
          ..clear()
          ..addAll(results[1]);
        _tasksFailed = false;
      });
    } catch (error, stackTrace) {
      _logLoadError('tasks', error, stackTrace);
      if (!mounted || requestId != _tasksRequestId) return;

      setState(() => _tasksFailed = true);
    }
  }

  Future<void> _updateHabit(Habit habit) async {
    try {
      await _habitDataSource.updateHabit(habit);

      if (!mounted) return;

      setState(() {
        final index = _habits.indexWhere((item) => item.id == habit.id);

        if (index != -1) {
          _habits[index] = habit;
        }
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to update habit. Please try again.'),
        ),
      );
    }
  }

  Future<void> _reorderHabits(List<Habit> ordered) async {
    setState(() {
      _habits
        ..clear()
        ..addAll([
          for (var i = 0; i < ordered.length; i++) ordered[i].withSortOrder(i),
        ]);
    });

    try {
      await _habitDataSource.saveOrder([for (final habit in ordered) habit.id]);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save the new order. Please try again.'),
        ),
      );
      await _reloadAllData();
    }
  }

  Future<bool> _deleteHabit(String id) async {
    final habit = _habits.where((habit) => habit.id == id).firstOrNull;

    try {
      // Read before deleting, because deleting removes the history too.
      final history = await _habitDataSource.getHistory(id);
      await _habitDataSource.deleteHabit(id);

      if (!mounted) return false;

      setState(() {
        _habits.removeWhere((habit) => habit.id == id);
      });
      if (habit != null) {
        _offerUndo('Habit deleted', () async {
          await _habitDataSource.restoreHabit(habit, history);
          if (mounted) await _loadHabits();
        });
      }

      return true;
    } catch (error) {
      if (!mounted) return false;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to delete habit. Please try again.'),
        ),
      );

      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
      floatingActionButton: _selectedIndex == 1 && !_tasksFailed
          ? FloatingActionButton.extended(
              onPressed: _openAddTaskScreen,
              icon: const Icon(Icons.add),
              label: const Text('Add Task'),
            )
          : null,
      bottomNavigationBar: AppNavigationBar(
        selectedIndex: _selectedIndex,
        onSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
    );
  }
}
