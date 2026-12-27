import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._() : _testDatabase = null;

  AppDatabase.forTesting(Database database) : _testDatabase = database;

  static final AppDatabase instance = AppDatabase._();

  static Database? _database;

  final Database? _testDatabase;

  Future<Database> get database async {
    if (_testDatabase != null) {
      return _testDatabase;
    }

    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'little_by_little.db');

    return await openDatabase(
      path,
      version: 12,
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );
  }

  Future<void> _createDatabase(Database db, int version) async {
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

    await _createHabitLogsTable(db);
    await _createDailyTasksTable(db);
    await createTagTables(db);
    await addSortOrderColumns(db);
    await addPastRulesColumn(db);
    await addBreaksColumn(db);
    await addReminderColumn(db);
    await addRepeatColumn(db);
  }

  Future<void> _upgradeDatabase(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _createHabitLogsTable(db);
    }
    if (oldVersion < 3) {
      await _createDailyTasksTable(db);
    }
    if (oldVersion < 4) {
      final columns = await db.rawQuery('PRAGMA table_info(daily_tasks)');

      final hasPinnedColumn = columns.any(
        (column) => column['name'] == 'is_pinned',
      );

      if (!hasPinnedColumn) {
        await db.execute('''
      ALTER TABLE daily_tasks
      ADD COLUMN is_pinned INTEGER NOT NULL DEFAULT 0
    ''');
      }
    }
    if (oldVersion < 5) {
      await db.execute('''
    ALTER TABLE habits
    ADD COLUMN icon_key TEXT NOT NULL DEFAULT 'sprout'
  ''');

      await db.execute('''
    UPDATE habits
    SET icon_key = CASE emoji
      WHEN '📚' THEN 'book'
      WHEN '💧' THEN 'water'
      WHEN '🏃' THEN 'running'
      WHEN '🧘' THEN 'meditation'
      WHEN '💪' THEN 'fitness'
      WHEN '🎨' THEN 'art'
      WHEN '💤' THEN 'sleep'
      ELSE 'sprout'
    END
  ''');
    }
    if (oldVersion < 6) {
      await migrateDailyTasksToNullableDate(db);
    }
    if (oldVersion < 7) {
      await createTagTables(db);
    }
    if (oldVersion < 8) {
      await addSortOrderColumns(db);
    }
    if (oldVersion < 9) {
      await addPastRulesColumn(db);
    }
    if (oldVersion < 10) {
      await addBreaksColumn(db);
    }
    if (oldVersion < 11) {
      await addReminderColumn(db);
    }
    if (oldVersion < 12) {
      await addRepeatColumn(db);
    }
  }

  Future<void> _createHabitLogsTable(Database db) async {
    await db.execute('''
      CREATE TABLE habit_logs (
        habit_id TEXT NOT NULL,
        date TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        count INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (habit_id, date)
      )
    ''');
  }

  Future<void> _createDailyTasksTable(Database db) async {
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
  }
}

/// Schema version 6: a task's date becomes optional, so tasks can be undated.
///
/// SQLite can't drop a NOT NULL rule in place, so the table is rebuilt and
/// every row is copied across. [openDatabase] runs upgrades inside a
/// transaction, so a failure rolls the whole step back.
Future<void> migrateDailyTasksToNullableDate(Database db) async {
  await db.execute('''
    CREATE TABLE daily_tasks_new (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      description TEXT NOT NULL,
      date TEXT,
      is_completed INTEGER NOT NULL DEFAULT 0,
      is_pinned INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL
    )
  ''');

  await db.execute('''
    INSERT INTO daily_tasks_new
      (id, title, description, date, is_completed, is_pinned, created_at)
    SELECT
      id, title, description, date, is_completed, is_pinned, created_at
    FROM daily_tasks
  ''');

  await db.execute('DROP TABLE daily_tasks');
  await db.execute('ALTER TABLE daily_tasks_new RENAME TO daily_tasks');
}

/// Schema version 7: customizable tags.
///
/// `tags` is generic (a name and a color), so other things, such as habits,
/// can use tags later through their own link table. `task_tags` links tasks to
/// tags. Foreign keys are not enabled in this database, so deleting a tag or
/// task also deletes its links in code (see the data sources).
Future<void> createTagTables(Database db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS tags (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      color_value INTEGER NOT NULL,
      created_at TEXT NOT NULL
    )
  ''');

  await db.execute('''
    CREATE TABLE IF NOT EXISTS task_tags (
      task_id TEXT NOT NULL,
      tag_id TEXT NOT NULL,
      PRIMARY KEY (task_id, tag_id)
    )
  ''');

  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_task_tags_tag_id ON task_tags (tag_id)',
  );
}

/// Schema version 8: a custom order for habits and tasks.
///
/// The column is left empty for existing rows, which keep their old order until
/// something is dragged. Tables that already have it, or don't exist, are
/// skipped, so running this twice is harmless.
Future<void> addSortOrderColumns(Database db) async {
  for (final table in ['habits', 'daily_tasks']) {
    final columns = await db.rawQuery('PRAGMA table_info($table)');
    if (columns.isEmpty) continue;
    if (columns.any((column) => column['name'] == 'sort_order')) continue;

    await db.execute('ALTER TABLE $table ADD COLUMN sort_order INTEGER');
  }
}

/// Schema version 9: habits remember their earlier settings.
///
/// Existing habits start with no history. Like [addSortOrderColumns], running
/// this twice is harmless.
Future<void> addPastRulesColumn(Database db) async {
  final columns = await db.rawQuery('PRAGMA table_info(habits)');
  if (columns.isEmpty) return;
  if (columns.any((column) => column['name'] == 'past_rules')) return;

  await db.execute('ALTER TABLE habits ADD COLUMN past_rules TEXT');
}

/// Schema version 10: habits can be paused and archived.
Future<void> addBreaksColumn(Database db) async {
  final columns = await db.rawQuery('PRAGMA table_info(habits)');
  if (columns.isEmpty) return;
  if (columns.any((column) => column['name'] == 'breaks')) return;

  await db.execute('ALTER TABLE habits ADD COLUMN breaks TEXT');
}

/// Schema version 11: habits can have a daily reminder time.
Future<void> addReminderColumn(Database db) async {
  final columns = await db.rawQuery('PRAGMA table_info(habits)');
  if (columns.isEmpty) return;
  if (columns.any((column) => column['name'] == 'reminder_minutes')) return;

  await db.execute('ALTER TABLE habits ADD COLUMN reminder_minutes INTEGER');
}

/// Schema version 12: daily tasks can repeat.
Future<void> addRepeatColumn(Database db) async {
  final columns = await db.rawQuery('PRAGMA table_info(daily_tasks)');
  if (columns.isEmpty) return;
  if (columns.any((column) => column['name'] == 'repeat')) return;

  await db.execute('ALTER TABLE daily_tasks ADD COLUMN repeat TEXT');
}
