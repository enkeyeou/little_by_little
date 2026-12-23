import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/models/tag.dart';

class TagLocalDataSource {
  final AppDatabase _appDatabase;

  TagLocalDataSource({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  /// Every tag, in the order they were created.
  Future<List<Tag>> getAllTags() async {
    final db = await _appDatabase.database;
    final rows = await db.query('tags', orderBy: 'created_at ASC');
    return rows.map(Tag.fromMap).toList();
  }

  Future<void> insertTag(Tag tag) async {
    final db = await _appDatabase.database;
    await db.insert(
      'tags',
      tag.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateTag(Tag tag) async {
    final db = await _appDatabase.database;
    await db.update('tags', tag.toMap(), where: 'id = ?', whereArgs: [tag.id]);
  }

  /// Deletes a tag and removes it from every task. The tasks are kept.
  Future<void> deleteTag(String id) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.delete('task_tags', where: 'tag_id = ?', whereArgs: [id]);
      await txn.delete('tags', where: 'id = ?', whereArgs: [id]);
    });
  }

  /// How many tasks use each tag, by tag id. Tags nobody uses are left out.
  Future<Map<String, int>> getTaskCounts() async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery('''
      SELECT tt.tag_id AS tag_id, COUNT(*) AS uses
      FROM task_tags tt
      INNER JOIN tags g ON g.id = tt.tag_id
      GROUP BY tt.tag_id
    ''');
    return {
      for (final row in rows) row['tag_id'] as String: row['uses'] as int,
    };
  }
}
