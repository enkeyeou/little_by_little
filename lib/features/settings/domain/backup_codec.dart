import 'dart:convert';

import '../../daily_tasks/domain/models/daily_task.dart';
import '../../daily_tasks/domain/models/tag.dart';
import '../../habits/domain/models/habit.dart';
import '../../habits/domain/models/habit_progress.dart';

/// Everything the app stores, in one bundle.
class BackupData {
  final List<Habit> habits;
  final List<HabitProgress> progress;
  final List<DailyTask> tasks;
  final List<Tag> tags;

  const BackupData({
    required this.habits,
    required this.progress,
    required this.tasks,
    this.tags = const [],
  });
}

/// Thrown when pasted text isn't a usable backup. [message] is safe to show.
class BackupFormatException implements Exception {
  final String message;

  const BackupFormatException(this.message);

  @override
  String toString() => message;
}

/// Turns [BackupData] into text and back.
///
/// The format is a single JSON object, so it can be pasted into a note or an
/// email and restored later.
class BackupCodec {
  static const String appId = 'little_by_little';

  /// Version 2: a task's date may be null (undated tasks).
  /// Version 3: adds tags, and each task lists its tag ids.
  /// Version 4: habits and tasks carry their custom order.
  /// Version 5: habits carry their earlier settings.
  /// Version 6: habits carry their pauses and archives.
  /// Version 7: habits carry their reminder times.
  /// Version 8: tasks can repeat.
  ///
  /// Older backups still restore: they simply lack what was added later.
  static const int currentVersion = 8;

  static const String notABackupMessage =
      "That doesn't look like a Little by Little backup.";
  static const String newerVersionMessage =
      'This backup was made by a newer version of the app. '
      'Update the app and try again.';

  static String encode(BackupData data, {DateTime? exportedAt}) {
    return jsonEncode({
      'app': appId,
      'version': currentVersion,
      'exported_at': (exportedAt ?? DateTime.now()).toIso8601String(),
      'habits': [for (final habit in data.habits) habit.toMap()],
      'progress': [for (final item in data.progress) item.toMap()],
      'tasks': [for (final task in data.tasks) task.toBackupMap()],
      'tags': [for (final tag in data.tags) tag.toMap()],
    });
  }

  /// Reads a backup, or throws [BackupFormatException] with a friendly reason.
  ///
  /// It is all-or-nothing: one unreadable entry rejects the whole backup, so a
  /// restore never half-applies a damaged file.
  static BackupData decode(String text) {
    final Object? root;
    try {
      root = jsonDecode(text.trim());
    } on FormatException {
      throw const BackupFormatException(notABackupMessage);
    }

    if (root is! Map<String, dynamic> || root['app'] != appId) {
      throw const BackupFormatException(notABackupMessage);
    }

    final version = root['version'];
    if (version is! int) {
      throw const BackupFormatException(notABackupMessage);
    }
    if (version > currentVersion) {
      throw const BackupFormatException(newerVersionMessage);
    }

    final habits = _readList(root, 'habits', Habit.fromMap);
    final progress = _readList(root, 'progress', HabitProgress.fromMap);
    final tasks = _readList(root, 'tasks', DailyTask.fromMap);
    // Backups from before tags existed have no "tags" list.
    final tags = root.containsKey('tags')
        ? _readList(root, 'tags', Tag.fromMap)
        : <Tag>[];

    // A log for a habit that isn't in the backup would be an orphan.
    final habitIds = {for (final habit in habits) habit.id};
    // So would a task pointing at a tag that isn't in the backup.
    final tagIds = {for (final tag in tags) tag.id};

    return BackupData(
      habits: habits,
      progress: progress
          .where((item) => habitIds.contains(item.habitId))
          .toList(),
      tasks: [
        for (final task in tasks)
          task.copyWith(tagIds: task.tagIds.where(tagIds.contains).toList()),
      ],
      tags: tags,
    );
  }

  static List<T> _readList<T>(
    Map<String, dynamic> root,
    String key,
    T Function(Map<String, dynamic> map) parse,
  ) {
    final raw = root[key];
    if (raw is! List) {
      throw BackupFormatException('The backup is missing its "$key" list.');
    }

    final result = <T>[];
    for (var i = 0; i < raw.length; i++) {
      try {
        final item = raw[i];
        if (item is! Map) throw const FormatException();
        result.add(parse(Map<String, dynamic>.from(item)));
      } on Object {
        throw BackupFormatException(
          'Entry ${i + 1} in "$key" could not be read.',
        );
      }
    }
    return result;
  }
}
