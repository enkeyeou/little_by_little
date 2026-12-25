import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/models/daily_task.dart';

class DailyTaskLocalDataSource {
  final AppDatabase _appDatabase;

  DailyTaskLocalDataSource({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  Future<void> insertTask(DailyTask task) async {
    final db = await _appDatabase.database;

    await db.transaction((txn) async {
      await txn.insert(
        'daily_tasks',
        task.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await _replaceTagLinks(txn, task);
    });
  }

  Future<List<DailyTask>> getTasksForDate(DateTime date) async {
    final db = await _appDatabase.database;

    final dateKey = _formatDate(date);

    final results = await db.query(
      'daily_tasks',
      where: 'date = ?',
      whereArgs: [dateKey],
      orderBy: 'created_at ASC',
    );

    return _withTags(db, results.map(DailyTask.fromMap).toList());
  }

  Future<List<DailyTask>> getAllTasks() async {
    final db = await _appDatabase.database;

    final results = await db.query(
      'daily_tasks',
      orderBy: 'date ASC, created_at ASC',
    );

    return _withTags(db, results.map(DailyTask.fromMap).toList());
  }

  Future<void> updateTask(DailyTask task) async {
    final db = await _appDatabase.database;

    await db.transaction((txn) async {
      await txn.update(
        'daily_tasks',
        task.toMap(),
        where: 'id = ?',
        whereArgs: [task.id],
      );
      await _replaceTagLinks(txn, task);
    });
  }

  /// Stores the position of each task, without touching anything else.
  Future<void> saveOrder(List<String> ids) async {
    final db = await _appDatabase.database;

    await db.transaction((txn) async {
      for (var i = 0; i < ids.length; i++) {
        await txn.update(
          'daily_tasks',
          {'sort_order': i},
          where: 'id = ?',
          whereArgs: [ids[i]],
        );
      }
    });
  }

  Future<void> deleteTask(String id) async {
    final db = await _appDatabase.database;

    await db.transaction((txn) async {
      await txn.delete('task_tags', where: 'task_id = ?', whereArgs: [id]);
      await txn.delete('daily_tasks', where: 'id = ?', whereArgs: [id]);
    });
  }

  /// Makes the stored tag links for [task] match its tag ids.
  Future<void> _replaceTagLinks(DatabaseExecutor db, DailyTask task) async {
    await db.delete('task_tags', where: 'task_id = ?', whereArgs: [task.id]);

    for (final tagId in task.tagIds.toSet()) {
      await db.insert('task_tags', {
        'task_id': task.id,
        'tag_id': tagId,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  /// Fills in each task's tag ids. Links to tags that no longer exist are
  /// ignored, and tags keep the order they were created in.
  Future<List<DailyTask>> _withTags(
    DatabaseExecutor db,
    List<DailyTask> tasks,
  ) async {
    if (tasks.isEmpty) return tasks;

    final links = await db.rawQuery('''
      SELECT tt.task_id AS task_id, tt.tag_id AS tag_id
      FROM task_tags tt
      INNER JOIN tags g ON g.id = tt.tag_id
      ORDER BY g.created_at ASC
    ''');

    final byTask = <String, List<String>>{};
    for (final row in links) {
      (byTask[row['task_id'] as String] ??= []).add(row['tag_id'] as String);
    }

    return [
      for (final task in tasks)
        byTask.containsKey(task.id)
            ? task.copyWith(tagIds: byTask[task.id])
            : task,
    ];
  }

  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}
