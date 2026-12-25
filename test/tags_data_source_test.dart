import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/core/database/app_database.dart';
import 'package:little_by_little/features/daily_tasks/data/datasources/daily_task_local_data_source.dart';
import 'package:little_by_little/features/daily_tasks/data/datasources/tag_local_data_source.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/tag.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The daily_tasks table as of schema version 6 (before tags existed).
const _tasksTable = '''
  CREATE TABLE daily_tasks (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    date TEXT,
    is_completed INTEGER NOT NULL DEFAULT 0,
    is_pinned INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL
  )
''';

Tag _tag(String id, String name, {int day = 1}) => Tag(
  id: id,
  name: name,
  color: const Color(0xFF80CFA0),
  createdAt: DateTime(2026, 12, day),
);

DailyTask _task(String id, {List<String> tags = const [], DateTime? date}) =>
    DailyTask(
      id: id,
      title: 'Task $id',
      date: date ?? DateTime(2026, 12, 18),
      createdAt: DateTime(2026, 12, 1),
      tagIds: tags,
    );

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('tags and task tags', () {
    late Database db;
    late TagLocalDataSource tags;
    late DailyTaskLocalDataSource tasks;

    setUp(() async {
      db = await databaseFactory.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            await db.execute(_tasksTable);
            await createTagTables(db);
            await addSortOrderColumns(db);
          },
        ),
      );
      final appDatabase = AppDatabase.forTesting(db);
      tags = TagLocalDataSource(appDatabase: appDatabase);
      tasks = DailyTaskLocalDataSource(appDatabase: appDatabase);
    });

    tearDown(() async {
      await db.close();
    });

    test('saves tags and lists them in the order they were created', () async {
      await tags.insertTag(_tag('b', 'Home', day: 2));
      await tags.insertTag(_tag('a', 'Work', day: 1));

      final all = await tags.getAllTags();

      expect(all.map((t) => t.name), ['Work', 'Home']);
      expect(all.first.color, const Color(0xFF80CFA0));
    });

    test('renames and recolors a tag without changing its identity', () async {
      await tags.insertTag(_tag('a', 'Work'));

      await tags.updateTag(
        _tag('a', 'Office').copyWith(color: const Color(0xFFE5A0B5)),
      );

      final saved = (await tags.getAllTags()).single;
      expect(saved.id, 'a');
      expect(saved.name, 'Office');
      expect(saved.color, const Color(0xFFE5A0B5));
    });

    test('a task keeps the tags it was saved with', () async {
      await tags.insertTag(_tag('work', 'Work', day: 1));
      await tags.insertTag(_tag('home', 'Home', day: 2));

      await tasks.insertTask(_task('t1', tags: ['home', 'work']));
      await tasks.insertTask(_task('t2'));

      final all = await tasks.getAllTasks();
      final byId = {for (final t in all) t.id: t};

      // Tags come back in the order the tags were created.
      expect(byId['t1']!.tagIds, ['work', 'home']);
      expect(byId['t2']!.tagIds, isEmpty);

      final onTheDay = await tasks.getTasksForDate(DateTime(2026, 12, 18));
      expect(onTheDay.firstWhere((t) => t.id == 't1').tagIds, ['work', 'home']);
    });

    test('updating a task changes its tags', () async {
      await tags.insertTag(_tag('work', 'Work'));
      await tags.insertTag(_tag('home', 'Home', day: 2));
      await tasks.insertTask(_task('t1', tags: ['work']));

      await tasks.updateTask(_task('t1', tags: ['home']));
      expect((await tasks.getAllTasks()).single.tagIds, ['home']);

      await tasks.updateTask(_task('t1'));
      expect((await tasks.getAllTasks()).single.tagIds, isEmpty);
    });

    test('deleting a tag removes it from tasks but keeps the tasks', () async {
      await tags.insertTag(_tag('work', 'Work'));
      await tags.insertTag(_tag('home', 'Home', day: 2));
      await tasks.insertTask(_task('t1', tags: ['work', 'home']));
      await tasks.insertTask(_task('t2', tags: ['work']));

      await tags.deleteTag('work');

      final all = await tasks.getAllTasks();
      expect(all.map((t) => t.id), ['t1', 't2']);
      expect(all.firstWhere((t) => t.id == 't1').tagIds, ['home']);
      expect(all.firstWhere((t) => t.id == 't2').tagIds, isEmpty);
      expect((await tags.getAllTags()).map((t) => t.id), ['home']);
      expect(await db.query('task_tags', where: "tag_id = 'work'"), isEmpty);
    });

    test('deleting a task removes its tag links but not the tag', () async {
      await tags.insertTag(_tag('work', 'Work'));
      await tasks.insertTask(_task('t1', tags: ['work']));
      await tasks.insertTask(_task('t2', tags: ['work']));

      await tasks.deleteTask('t1');

      expect(await db.query('task_tags', where: "task_id = 't1'"), isEmpty);
      expect((await tasks.getAllTasks()).single.tagIds, ['work']);
      expect((await tags.getAllTags()).length, 1);
    });

    test('ignores a link to a tag that no longer exists', () async {
      await tasks.insertTask(_task('t1', tags: ['ghost']));

      expect((await tasks.getAllTasks()).single.tagIds, isEmpty);
    });

    test('counts how many tasks use each tag', () async {
      await tags.insertTag(_tag('work', 'Work'));
      await tags.insertTag(_tag('home', 'Home', day: 2));
      await tags.insertTag(_tag('unused', 'Unused', day: 3));
      await tasks.insertTask(_task('t1', tags: ['work', 'home']));
      await tasks.insertTask(_task('t2', tags: ['work']));

      expect(await tags.getTaskCounts(), {'work': 2, 'home': 1});
    });

    test('an undated task can have tags too', () async {
      await tags.insertTag(_tag('work', 'Work'));
      await tasks.insertTask(
        DailyTask(
          id: 'u',
          title: 'Someday',
          date: null,
          createdAt: DateTime(2026, 12, 1),
          tagIds: const ['work'],
        ),
      );

      final saved = (await tasks.getAllTasks()).single;
      expect(saved.isUndated, true);
      expect(saved.tagIds, ['work']);
    });
  });

  group('upgrading to the tags schema', () {
    late Directory dir;
    late String path;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('lbl_tags_');
      path = p.join(dir.path, 'little_by_little_test.db');
    });

    tearDown(() async {
      await databaseFactory.deleteDatabase(path);
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    test('version 6 tasks survive and can then be tagged', () async {
      final oldDb = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 6,
          onCreate: (db, version) async {
            await db.execute(_tasksTable);
            await db.insert('daily_tasks', {
              'id': 'old',
              'title': 'Call the bank',
              'description': 'Ask about the card',
              'date': '2026-12-10',
              'is_completed': 0,
              'is_pinned': 1,
              'created_at': '2026-12-01T09:00:00.000',
            });
          },
        ),
      );
      await oldDb.close();

      final newDb = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 8,
          onUpgrade: (db, oldVersion, newVersion) async {
            if (oldVersion < 7) await createTagTables(db);
            if (oldVersion < 8) await addSortOrderColumns(db);
          },
        ),
      );

      final appDatabase = AppDatabase.forTesting(newDb);
      final tags = TagLocalDataSource(appDatabase: appDatabase);
      final tasks = DailyTaskLocalDataSource(appDatabase: appDatabase);

      final before = (await tasks.getAllTasks()).single;
      expect(before.title, 'Call the bank');
      expect(before.isPinned, true);
      expect(before.tagIds, isEmpty);

      await tags.insertTag(_tag('work', 'Work'));
      await tasks.updateTask(before.copyWith(tagIds: ['work']));
      expect((await tasks.getAllTasks()).single.tagIds, ['work']);

      await newDb.close();
    });

    test('creating the tag tables twice is harmless', () async {
      final db = await databaseFactory.openDatabase(inMemoryDatabasePath);
      await createTagTables(db);
      await createTagTables(db);

      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
      );
      expect(tables.map((row) => row['name']), ['tags', 'task_tags']);

      await db.close();
    });
  });
}
