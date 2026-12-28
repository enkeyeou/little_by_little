import 'package:material_ui/material_ui.dart';

import '../core/widgets/load_error_view.dart';
import '../features/history/presentation/screens/history_screen.dart';
import '../features/reminders/reminders.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/insights/presentation/screens/insights_screen.dart';
import '../features/habits/presentation/screens/add_habit_screen.dart';
import '../features/habits/presentation/screens/archived_habits_screen.dart';
import '../features/habits/domain/models/habit.dart';
import '../features/habits/data/datasources/habit_local_data_source.dart';
import '../features/daily_tasks/domain/models/daily_task.dart';
import '../features/daily_tasks/domain/models/tag.dart';
import '../features/daily_tasks/data/datasources/tag_local_data_source.dart';
import '../features/daily_tasks/presentation/screens/manage_tags_screen.dart';
import '../features/daily_tasks/data/datasources/daily_task_local_data_source.dart';
import '../features/daily_tasks/presentation/screens/daily_tasks_screen.dart';
import '../features/daily_tasks/presentation/screens/add_daily_task_screen.dart';
import 'controllers/habits_controller.dart';
import 'controllers/tags_controller.dart';
import 'controllers/tasks_controller.dart';
import 'day_watcher.dart';
import 'theme/theme_controller.dart';
import 'widgets/app_navigation_bar.dart';
import 'widgets/tasks_tab.dart';
import 'widgets/undo_snack_bar.dart';

class AppShell extends StatefulWidget {
  /// Swap in fakes for tests; each defaults to the real database-backed source.
  final HabitLocalDataSource? habitDataSource;
  final DailyTaskLocalDataSource? dailyTaskDataSource;
  final TagLocalDataSource? tagDataSource;

  /// Swap in a fixed clock for tests.
  final DateTime Function() clock;

  /// The app passes the real one; tests get none.
  final Reminders reminders;

  /// Shown as a choice in Settings when given.
  final ThemeController? theme;

  const AppShell({
    super.key,
    this.theme,
    this.reminders = const NoReminders(),
    this.clock = DateTime.now,
    this.habitDataSource,
    this.dailyTaskDataSource,
    this.tagDataSource,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  int _dataVersion = 0;

  late final HabitsController _habits = HabitsController(
    widget.habitDataSource ?? HabitLocalDataSource(),
  );
  late final TasksController _tasks = TasksController(
    widget.dailyTaskDataSource ?? DailyTaskLocalDataSource(),
    selectedDate: widget.clock(),
    clock: widget.clock,
  );
  late final TagsController _tags = TagsController(
    widget.tagDataSource ?? TagLocalDataSource(),
  );
  late final DayWatcher _dayWatcher = DayWatcher(
    clock: widget.clock,
    onNewDay: (previous, today) {
      _tasks.startNewDay(previous, today);
      // Plans further ahead as the days pass.
      _syncReminders();
    },
  );

  List<Widget> get _pages => [
    _habitPage(
      HomeScreen(
        key: ValueKey('home-$_dataVersion'),
        habits: _habits.habits,
        onHabitUpdated: _updateHabit,
        onHabitDeleted: _deleteHabit,
        onAddHabit: _openAddHabitScreen,
        onHabitsReordered: _reorderHabits,
      ),
    ),
    _tasksPage(),
    _habitPage(
      InsightsScreen(habits: _habits.habits, isActive: _selectedIndex == 2),
    ),
    _habitPage(
      HistoryScreen(
        habits: _habits.habits,
        isActive: _selectedIndex == 3,
        onHabitUpdated: _updateHabit,
        onHabitDeleted: _deleteHabit,
        onProgressChanged: _handleProgressChanged,
      ),
    ),
    SettingsScreen(
      onDataRestored: _reloadAllData,
      onManageTags: _openManageTags,
      onShowArchived: _openArchivedHabits,
      theme: widget.theme,
    ),
  ];

  /// [page], unless the habits it depends on couldn't be loaded.
  Widget _habitPage(Widget page) {
    if (!_habits.failed) return page;

    return LoadErrorView(
      title: "Couldn't load your habits",
      onRetry: _habits.load,
    );
  }

  Widget _tasksPage() {
    return TasksTab(
      tasksFailed: _tasks.failed,
      tagsFailed: _tags.failed,
      onRetryTasks: _tasks.load,
      onRetryTags: _tags.load,
      child: DailyTasksScreen(
        clock: widget.clock,
        tasks: _tasks.dayTasks,
        allTasks: _tasks.allTasks,
        selectedDate: _tasks.selectedDate,
        onDateChanged: _tasks.select,
        onTaskTapped: _openEditTaskScreen,
        onTaskUpdated: _updateDailyTask,
        onTaskDeleted: _deleteDailyTask,
        tags: _tags.tags,
        onManageTags: _openManageTags,
        onTasksReordered: _reorderDailyTasks,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    for (final controller in [_habits, _tasks, _tags]) {
      controller.addListener(_rebuild);
    }
    _habits.addListener(_syncReminders);
    _dayWatcher.start();
    _habits.load();
    _tasks.load();
    _tags.load();
  }

  @override
  void dispose() {
    _dayWatcher.dispose();
    _habits.dispose();
    _tasks.dispose();
    _tags.dispose();
    super.dispose();
  }

  void _rebuild() => setState(() {});

  void _syncReminders() {
    // A failed load has no habits, which would cancel every reminder.
    if (!_habits.failed) widget.reminders.sync(_habits.habits);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// Progress was edited from another tab; make Home re-read it.
  void _handleProgressChanged() {
    if (!mounted) return;
    setState(() => _dataVersion++);
  }

  /// Reloads everything from the database (used after restoring a backup).
  Future<void> _reloadAllData() async {
    await _habits.load();
    if (!mounted) return;

    // A new key makes Home rebuild its state and re-read progress.
    setState(() => _dataVersion++);

    await _tags.load();
    await _tasks.load();
  }

  Future<void> _openAddHabitScreen() async {
    final habit = await Navigator.push<Habit>(
      context,
      MaterialPageRoute(builder: (context) => const AddHabitScreen()),
    );

    if (habit == null) return;

    try {
      await _habits.add(habit);
    } catch (error, stackTrace) {
      debugPrint('Failed to save habit: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) _showMessage('Could not save habit: $error');
    }
  }

  Future<void> _updateHabit(Habit habit) async {
    try {
      await _habits.update(habit);
    } catch (error) {
      if (mounted) _showMessage('Failed to update habit. Please try again.');
    }
  }

  Future<void> _reorderHabits(List<Habit> ordered) async {
    try {
      await _habits.reorder(ordered);
    } catch (error) {
      if (!mounted) return;
      _showMessage('Failed to save the new order. Please try again.');
      await _reloadAllData();
    }
  }

  Future<bool> _deleteHabit(String id) async {
    try {
      final restore = await _habits.delete(id);
      if (!mounted) return false;

      if (restore != null) {
        showUndoSnackBar(
          ScaffoldMessenger.of(context),
          'Habit deleted',
          restore,
        );
      }
      return true;
    } catch (error) {
      if (mounted) _showMessage('Failed to delete habit. Please try again.');
      return false;
    }
  }

  Future<void> _addDailyTask(DailyTask task) async {
    try {
      await _tasks.add(task);
    } catch (error) {
      if (mounted) _showMessage('Failed to add task. Please try again.');
    }
  }

  Future<void> _updateDailyTask(DailyTask task) async {
    try {
      await _tasks.update(task);
    } catch (error) {
      if (mounted) _showMessage('Failed to update task. Please try again.');
    }
  }

  Future<void> _reorderDailyTasks(List<DailyTask> ordered) async {
    try {
      await _tasks.reorder(ordered);
    } catch (error) {
      if (!mounted) return;
      _showMessage('Failed to save the new order. Please try again.');
      await _tasks.load();
    }
  }

  Future<void> _deleteDailyTask(String id) async {
    try {
      final restore = await _tasks.delete(id);
      if (!mounted) return;

      if (restore != null) {
        showUndoSnackBar(
          ScaffoldMessenger.of(context),
          'Task deleted',
          restore,
        );
      }
      await _tasks.load();
    } catch (error) {
      if (mounted) _showMessage('Failed to delete task. Please try again.');
    }
  }

  /// Saves a new tag (from the task form) and returns it.
  Future<Tag?> _createTag(String name, Color color) async {
    try {
      return await _tags.create(name, color);
    } catch (error) {
      if (mounted) _showMessage('Could not save the tag. Please try again.');
      return null;
    }
  }

  Future<void> _openArchivedHabits() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => ArchivedHabitsScreen(
          habits: _habits.habits,
          onHabitUpdated: _updateHabit,
          onHabitDeleted: _deleteHabit,
        ),
      ),
    );
  }

  Future<void> _openManageTags() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (context) => const ManageTagsScreen()),
    );

    if (!mounted) return;
    // Deleting a tag also removes it from tasks, so reload those too.
    await _tags.load();
    await _tasks.load();
  }

  Future<void> _openAddTaskScreen() async {
    final task = await Navigator.push<DailyTask>(
      context,
      MaterialPageRoute(
        builder: (context) => AddDailyTaskScreen(
          initialDate: _tasks.selectedDate,
          onDelete: (_) {},
          tags: _tags.tags,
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
          initialDate: existingTask.date ?? _tasks.selectedDate,
          task: existingTask,
          onDelete: _deleteDailyTask,
          tags: _tags.tags,
          onCreateTag: _createTag,
        ),
      ),
    );

    if (updatedTask != null) {
      await _updateDailyTask(updatedTask);
      _announceIfUndated(updatedTask);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
      floatingActionButton: _selectedIndex == 1 && !_tasks.failed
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
