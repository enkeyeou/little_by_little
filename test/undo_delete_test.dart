import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/app_shell.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/core/database/app_database.dart';
import 'package:little_by_little/features/daily_tasks/data/datasources/daily_task_local_data_source.dart';
import 'package:little_by_little/features/daily_tasks/data/datasources/tag_local_data_source.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/tag.dart';
import 'package:little_by_little/features/habits/data/datasources/habit_local_data_source.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/habits/domain/models/habit_progress.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeHabits extends HabitLocalDataSource {
  @override
  Future<List<Habit>> getAllHabits() async => [];
}

class _FakeTags extends TagLocalDataSource {
  @override
  Future<List<Tag>> getAllTags() async => [];
}

class _FakeTasks extends DailyTaskLocalDataSource {
  final List<DailyTask> stored = [
    DailyTask(
      id: 'a',
      title: 'Water the plants',
      date: DateTime.now(),
      createdAt: DateTime.now(),
      isPinned: true,
      tagIds: const ['home'],
      sortOrder: 3,
    ),
  ];

  @override
  Future<List<DailyTask>> getTasksForDate(DateTime date) async => [
    for (final task in stored)
      if (DailyTask.isSameDay(task.date, date)) task,
  ];

  @override
  Future<List<DailyTask>> getAllTasks() async => List.of(stored);

  @override
  Future<void> deleteTask(String id) async =>
      stored.removeWhere((task) => task.id == id);

  @override
  Future<void> insertTask(DailyTask task) async => stored.add(task);
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('Undo brings a deleted task back as it was', (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tasks = _FakeTasks();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: AppShell(
          habitDataSource: _FakeHabits(),
          dailyTaskDataSource: tasks,
          tagDataSource: _FakeTags(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> tapAndSettle(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tapAndSettle(find.text('Tasks'));
    await tapAndSettle(find.byTooltip('Delete task'));
    await tapAndSettle(find.text('Delete'));
    expect(tasks.stored, isEmpty);
    expect(find.text('Water the plants'), findsNothing);

    await tapAndSettle(find.text('Undo'));

    final restored = tasks.stored.single;
    expect(restored.isPinned, isTrue);
    expect(restored.tagIds, ['home']);
    expect(restored.sortOrder, 3);
    expect(find.text('Water the plants'), findsOneWidget);
  });

  test('a restored habit has its history again', () async {
    final db = await databaseFactory.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);
    await db.execute('''
      CREATE TABLE habits (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT NOT NULL,
        emoji TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        color_value INTEGER NOT NULL,
        tracking_type TEXT NOT NULL,
        counter_goal INTEGER,
        counter_unit TEXT NOT NULL,
        counter_goal_period TEXT NOT NULL,
        schedule_type TEXT NOT NULL,
        selected_weekdays TEXT NOT NULL,
        every_n_days INTEGER NOT NULL,
        weekly_target INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        sort_order INTEGER,
        past_rules TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE habit_logs (
        habit_id TEXT NOT NULL,
        date TEXT NOT NULL,
        is_completed INTEGER NOT NULL,
        count INTEGER NOT NULL,
        PRIMARY KEY (habit_id, date)
      )
    ''');

    final source = HabitLocalDataSource(
      appDatabase: AppDatabase.forTesting(db),
    );
    final habit = Habit(
      id: 'walk',
      name: 'Walk',
      emoji: '',
      color: const Color(0xFF80CFA0),
      trackingType: TrackingType.completion,
      scheduleType: HabitScheduleType.everyDay,
      createdAt: DateTime(2026, 12, 1),
      sortOrder: 2,
    );
    final progress = HabitProgress(
      habitId: 'walk',
      date: DateTime(2026, 12, 2),
      isCompleted: true,
    );
    await source.restoreHabit(habit, [progress]);

    final history = await source.getHistory('walk');
    await source.deleteHabit('walk');
    expect(await source.getHistory('walk'), isEmpty);

    await source.restoreHabit(habit, history);

    expect((await source.getAllHabits()).single.sortOrder, 2);
    expect((await source.getHistory('walk')).single.isCompleted, isTrue);
  });
}
