import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/core/database/app_database.dart';
import 'package:little_by_little/core/utils/ordering.dart';
import 'package:little_by_little/features/daily_tasks/data/datasources/daily_task_local_data_source.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/domain/task_order.dart';
import 'package:little_by_little/features/habits/data/datasources/habit_local_data_source.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

DailyTask _task(
  String id, {
  int day = 1,
  int created = 1,
  bool pinned = false,
  int? order,
}) => DailyTask(
  id: id,
  title: 'Task $id',
  date: DateTime(2026, 12, day),
  isPinned: pinned,
  createdAt: DateTime(2026, 11, created),
  sortOrder: order,
);

Habit _habit(String id, {required int created}) => Habit(
  id: id,
  name: 'Habit $id',
  emoji: '',
  color: const Color(0xFF80CFA0),
  trackingType: TrackingType.completion,
  scheduleType: HabitScheduleType.everyDay,
  createdAt: DateTime(2026, 12, created),
);

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('ordering rules', () {
    test('only the moved items change places', () {
      final result = applySubsetOrder(
        ['a', 'b', 'c', 'd'],
        ['d', 'b'],
        (item) => item,
      );

      expect(result, ['a', 'd', 'c', 'b']);
    });

    test('pinned first, then custom order, then never positioned', () {
      final tasks = [
        _task('new', created: 1),
        _task('second', order: 1),
        _task('first', order: 0, created: 5),
        _task('pinned', pinned: true, order: 9),
      ]..sort(compareTasks);

      expect(tasks.map((task) => task.id), [
        'pinned',
        'first',
        'second',
        'new',
      ]);
    });

    test('reordering one day leaves other days alone', () {
      final all = [
        _task('a', created: 1),
        _task('other', day: 2),
        _task('b', created: 2),
      ];

      final result = reorderDay(all, [all[2], all[0]]);

      expect(result.map((task) => task.id), ['b', 'a']);
      expect(result.map((task) => task.sortOrder), [0, 1]);
    });

    test('a task keeps its position unless it changes day', () {
      final task = _task('a', order: 3);

      expect(task.copyWith(isCompleted: true).sortOrder, 3);
      expect(task.copyWith(title: 'Renamed').sortOrder, 3);
      expect(task.copyWith(date: DateTime(2026, 12, 1)).sortOrder, 3);
      expect(task.copyWith(date: DateTime(2026, 12, 2)).sortOrder, null);
      expect(task.copyWith(clearDate: true).sortOrder, null);
    });
  });

  group('saved order', () {
    late Database db;
    late AppDatabase appDatabase;

    setUp(() async {
      db = await databaseFactory.openDatabase(inMemoryDatabasePath);
      // The tables as they were before version 8.
      await db.execute('''
        CREATE TABLE habits (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          description TEXT NOT NULL,
          emoji TEXT NOT NULL,
          icon_key TEXT NOT NULL DEFAULT 'sprout',
          color_value INTEGER NOT NULL,
          tracking_type TEXT NOT NULL,
          counter_goal INTEGER,
          counter_unit TEXT NOT NULL,
          counter_goal_period TEXT NOT NULL,
          schedule_type TEXT NOT NULL,
          selected_weekdays TEXT NOT NULL,
          every_n_days INTEGER NOT NULL,
          weekly_target INTEGER NOT NULL,
          created_at TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE daily_tasks (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT NOT NULL,
          date TEXT,
          is_completed INTEGER NOT NULL DEFAULT 0,
          is_pinned INTEGER NOT NULL DEFAULT 0,
          created_at TEXT NOT NULL
        )
      ''');
      await createTagTables(db);
      await addSortOrderColumns(db);
      appDatabase = AppDatabase.forTesting(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('adding the columns twice is harmless', () async {
      await addSortOrderColumns(db);
    });

    test('habits are newest first until reordered', () async {
      final habits = HabitLocalDataSource(appDatabase: appDatabase);
      await habits.insertHabit(_habit('a', created: 1));
      await habits.insertHabit(_habit('b', created: 2));

      expect((await habits.getAllHabits()).map((h) => h.id), ['b', 'a']);
    });

    test('habit order survives edits, and new habits go last', () async {
      final habits = HabitLocalDataSource(appDatabase: appDatabase);
      await habits.insertHabit(_habit('a', created: 1));
      await habits.insertHabit(_habit('b', created: 2));

      await habits.saveOrder(['a', 'b']);
      final first = (await habits.getAllHabits()).first;
      await habits.updateHabit(first);
      await habits.insertHabit(_habit('c', created: 3));
      await habits.insertHabit(_habit('d', created: 4));

      expect((await habits.getAllHabits()).map((h) => h.id), [
        'a',
        'b',
        'c',
        'd',
      ]);
    });

    test('task order is saved without changing the tasks', () async {
      final tasks = DailyTaskLocalDataSource(appDatabase: appDatabase);
      await tasks.insertTask(_task('a', created: 1));
      await tasks.insertTask(_task('b', created: 2, pinned: true));

      await tasks.saveOrder(['b', 'a']);

      final saved = (await tasks.getAllTasks()).toList()..sort(compareTasks);
      expect(saved.map((task) => task.id), ['b', 'a']);
      expect(saved.map((task) => task.sortOrder), [0, 1]);
      expect(saved.first.isPinned, true);
      expect(saved.last.title, 'Task a');
    });
  });
}
