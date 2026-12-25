import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/core/database/app_database.dart';
import 'package:little_by_little/features/daily_tasks/data/datasources/daily_task_local_data_source.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The daily_tasks table as it was before undated tasks existed: the date was
/// required (schema version 5).
const _oldSchema = '''
  CREATE TABLE daily_tasks (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    date TEXT NOT NULL,
    is_completed INTEGER NOT NULL DEFAULT 0,
    is_pinned INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL
  )
''';

Future<void> _seedOldRows(Database db) async {
  await db.insert('daily_tasks', {
    'id': '1',
    'title': 'Call the bank',
    'description': 'Ask about the card',
    'date': '2026-12-10',
    'is_completed': 0,
    'is_pinned': 1,
    'created_at': '2026-12-01T09:00:00.000',
  });
  await db.insert('daily_tasks', {
    'id': '2',
    'title': 'Water the plants',
    'description': '',
    'date': '2026-12-18',
    'is_completed': 1,
    'is_pinned': 0,
    'created_at': '2026-12-02T09:00:00.000',
  });
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('migrateDailyTasksToNullableDate', () {
    late Database db;

    setUp(() async {
      db = await databaseFactory.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            await db.execute(_oldSchema);
            await _seedOldRows(db);
          },
        ),
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('the old table rejects a task without a date', () async {
      await expectLater(
        db.insert('daily_tasks', {
          'id': 'x',
          'title': 'Someday',
          'description': '',
          'date': null,
          'is_completed': 0,
          'is_pinned': 0,
          'created_at': '2026-12-03T09:00:00.000',
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('keeps every existing task exactly as it was', () async {
      final before = await db.query('daily_tasks', orderBy: 'id');

      await migrateDailyTasksToNullableDate(db);

      final after = await db.query('daily_tasks', orderBy: 'id');
      expect(after.toString(), before.toString());
      expect(after.length, 2);
    });

    test('lets tasks be saved, loaded and updated without a date', () async {
      await migrateDailyTasksToNullableDate(db);
      // Tasks now load their tags too, so the tag tables must exist.
      await createTagTables(db);
      await addSortOrderColumns(db);
      final dataSource = DailyTaskLocalDataSource(
        appDatabase: AppDatabase.forTesting(db),
      );

      await dataSource.insertTask(
        DailyTask(
          id: 'u',
          title: 'Someday: learn guitar',
          date: null,
          createdAt: DateTime(2026, 12, 3, 9),
        ),
      );

      final all = await dataSource.getAllTasks();
      expect(all.length, 3);
      expect(all.where((task) => task.isUndated).single.id, 'u');

      // Date queries ignore undated tasks.
      final onTheDay = await dataSource.getTasksForDate(DateTime(2026, 12, 18));
      expect(onTheDay.map((task) => task.id), ['2']);

      // A task can be given a date, and have it removed again.
      final scheduled = all
          .firstWhere((task) => task.id == 'u')
          .copyWith(date: DateTime(2026, 12, 20));
      await dataSource.updateTask(scheduled);
      expect(
        (await dataSource.getTasksForDate(DateTime(2026, 12, 20))).single.id,
        'u',
      );

      await dataSource.updateTask(scheduled.copyWith(clearDate: true));
      final reloaded = (await dataSource.getAllTasks()).firstWhere(
        (task) => task.id == 'u',
      );
      expect(reloaded.isUndated, true);
    });

    test('leaves no temporary table behind', () async {
      await migrateDailyTasksToNullableDate(db);

      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      expect(tables.map((row) => row['name']), ['daily_tasks']);
    });
  });

  group('upgrading an existing database file', () {
    late Directory dir;
    late String path;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('lbl_migration_');
      path = p.join(dir.path, 'little_by_little_test.db');
    });

    tearDown(() async {
      await databaseFactory.deleteDatabase(path);
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    test('version 5 data survives the upgrade to the latest version', () async {
      // An install made before undated tasks existed.
      final oldDb = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 5,
          onCreate: (db, version) async {
            await db.execute(_oldSchema);
            await _seedOldRows(db);
          },
        ),
      );
      await oldDb.close();

      // The app updates and opens the same file at the new version.
      final newDb = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 7,
          onUpgrade: (db, oldVersion, newVersion) async {
            if (oldVersion < 6) await migrateDailyTasksToNullableDate(db);
            if (oldVersion < 7) await createTagTables(db);
          },
        ),
      );

      final tasks = await DailyTaskLocalDataSource(
        appDatabase: AppDatabase.forTesting(newDb),
      ).getAllTasks();

      expect(tasks.map((task) => task.id), ['1', '2']);
      expect(tasks.first.isPinned, true);
      expect(tasks.last.isCompleted, true);
      expect(tasks.every((task) => !task.isUndated), true);

      await newDb.close();
    });
  });
}
