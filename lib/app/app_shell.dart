import 'package:material_ui/material_ui.dart';

import 'theme/app_colors.dart';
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

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  int _dataVersion = 0;
  final List<Habit> _habits = [];
  final HabitLocalDataSource _habitDataSource = HabitLocalDataSource();
  final List<DailyTask> _dailyTasks = [];
  final List<DailyTask> _allDailyTasks = [];
  final DailyTaskLocalDataSource _dailyTaskDataSource =
      DailyTaskLocalDataSource();
  DateTime _selectedTaskDate = DateTime.now();

  final List<Tag> _tags = [];
  final TagLocalDataSource _tagDataSource = TagLocalDataSource();

  List<Widget> get _pages => [
    HomeScreen(
      key: ValueKey('home-$_dataVersion'),
      habits: _habits,
      onHabitUpdated: _updateHabit,
      onHabitDeleted: _deleteHabit,
      onAddHabit: _openAddHabitScreen,
      onHabitsReordered: _reorderHabits,
    ),
    DailyTasksScreen(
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
    InsightsScreen(habits: _habits, isActive: _selectedIndex == 2),
    HistoryScreen(
      habits: _habits,
      isActive: _selectedIndex == 3,
      onHabitUpdated: _updateHabit,
      onHabitDeleted: _deleteHabit,
      onProgressChanged: _handleProgressChanged,
    ),
    SettingsScreen(
      onDataRestored: _reloadAllData,
      onManageTags: _openManageTags,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadHabits();
    _loadDailyTasks(DateTime.now());
    _loadTags();
  }

  Future<void> _loadHabits() async {
    final savedHabits = await _habitDataSource.getAllHabits();

    if (!mounted) return;

    setState(() {
      _habits.addAll(savedHabits);
    });
  }

  /// Progress was edited from another tab; make Home re-read it.
  void _handleProgressChanged() {
    if (!mounted) return;
    setState(() => _dataVersion++);
  }

  /// Reloads everything from the database (used after restoring a backup).
  Future<void> _reloadAllData() async {
    final savedHabits = await _habitDataSource.getAllHabits();
    if (!mounted) return;

    setState(() {
      _habits
        ..clear()
        ..addAll(savedHabits);
      // A new key makes Home rebuild its state and re-read progress.
      _dataVersion++;
    });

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
    final saved = await _tagDataSource.getAllTags();
    if (!mounted) return;

    setState(() {
      _tags
        ..clear()
        ..addAll(saved);
    });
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

  Future<void> _deleteDailyTask(String id) async {
    try {
      await _dailyTaskDataSource.deleteTask(id);

      if (!mounted) return;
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
    final results = await Future.wait([
      _dailyTaskDataSource.getTasksForDate(date),
      _dailyTaskDataSource.getAllTasks(),
    ]);

    final savedTasks = results[0];
    final allSavedTasks = results[1];

    if (!mounted) return;

    setState(() {
      _dailyTasks
        ..clear()
        ..addAll(savedTasks);

      _allDailyTasks
        ..clear()
        ..addAll(allSavedTasks);
    });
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
    try {
      await _habitDataSource.deleteHabit(id);

      if (!mounted) return false;

      setState(() {
        _habits.removeWhere((habit) => habit.id == id);
      });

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
      floatingActionButton: _selectedIndex == 1
          ? FloatingActionButton.extended(
              onPressed: _openAddTaskScreen,
              icon: const Icon(Icons.add),
              label: const Text('Add Task'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primary.withValues(alpha: 0.15),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist),
            label: 'Tasks',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Insights',
          ),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
