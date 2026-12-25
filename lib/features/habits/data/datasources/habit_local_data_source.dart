import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/models/habit.dart';

class HabitLocalDataSource {
  final AppDatabase _appDatabase;

  HabitLocalDataSource({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase.instance;

  Future<void> insertHabit(Habit habit) async {
    final db = await _appDatabase.database;

    await db.insert(
      'habits',
      habit.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Habit>> getAllHabits() async {
    final db = await _appDatabase.database;

    // Custom order first. Once one exists, habits added later follow it oldest
    // first; until then the newest habit comes first.
    final results = await db.query(
      'habits',
      orderBy:
          'sort_order IS NULL, sort_order ASC, '
          'CASE WHEN EXISTS '
          '(SELECT 1 FROM habits WHERE sort_order IS NOT NULL) '
          'THEN created_at END ASC, '
          'created_at DESC',
    );

    return results.map((map) => Habit.fromMap(map)).toList();
  }

  Future<void> updateHabit(Habit habit) async {
    final db = await _appDatabase.database;

    await db.update(
      'habits',
      habit.toMap(),
      where: 'id = ?',
      whereArgs: [habit.id],
    );
  }

  /// Stores the position of each habit, without touching anything else.
  Future<void> saveOrder(List<String> ids) async {
    final db = await _appDatabase.database;

    await db.transaction((txn) async {
      for (var i = 0; i < ids.length; i++) {
        await txn.update(
          'habits',
          {'sort_order': i},
          where: 'id = ?',
          whereArgs: [ids[i]],
        );
      }
    });
  }

  Future<void> deleteHabit(String id) async {
    final db = await _appDatabase.database;

    await db.transaction((txn) async {
      await txn.delete('habit_logs', where: 'habit_id = ?', whereArgs: [id]);

      await txn.delete('habits', where: 'id = ?', whereArgs: [id]);
    });
  }
}
