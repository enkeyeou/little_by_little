import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/tag.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/habits/domain/models/habit_progress.dart';
import 'package:little_by_little/features/settings/domain/backup_codec.dart';

void main() {
  final water = Habit(
    id: 'water',
    name: 'Drink water',
    description: 'Stay hydrated',
    emoji: '',
    color: const Color(0xFF80CFA0),
    trackingType: TrackingType.counter,
    counterGoal: 8,
    counterUnit: 'glasses',
    counterGoalPeriod: CounterGoalPeriod.daily,
    scheduleType: HabitScheduleType.selectedDays,
    selectedWeekdays: {1, 3, 5},
    createdAt: DateTime(2026, 11, 2, 8, 30),
  );

  final walk = Habit(
    id: 'walk',
    name: 'Walking',
    emoji: '',
    color: const Color(0xFF5AB0E0),
    trackingType: TrackingType.completion,
    scheduleType: HabitScheduleType.everyDay,
    createdAt: DateTime(2026, 11, 5),
  );

  final logs = [
    HabitProgress(
      habitId: 'water',
      date: DateTime(2026, 12, 14),
      isCompleted: true,
      count: 8,
    ),
    HabitProgress(
      habitId: 'walk',
      date: DateTime(2026, 12, 15),
      isCompleted: true,
    ),
  ];

  final task = DailyTask(
    id: 't1',
    title: 'Call the bank',
    description: 'Ask about the card',
    date: DateTime(2026, 12, 18),
    isPinned: true,
    createdAt: DateTime(2026, 12, 17, 9),
  );

  String sample() => BackupCodec.encode(
    BackupData(habits: [water, walk], progress: logs, tasks: [task]),
    exportedAt: DateTime(2026, 12, 18, 10),
  );

  /// The friendly message decode() rejects [text] with, or null if it accepts.
  String? failureFor(String text) {
    try {
      BackupCodec.decode(text);
    } on BackupFormatException catch (error) {
      return error.message;
    }
    return null;
  }

  Map<String, dynamic> parsed() => jsonDecode(sample()) as Map<String, dynamic>;

  group('BackupCodec', () {
    test('round trip keeps habits, logs and tasks intact', () {
      final result = BackupCodec.decode(sample());

      expect(result.habits.length, 2);
      expect(result.habits[0].toMap().toString(), water.toMap().toString());
      expect(result.habits[1].toMap().toString(), walk.toMap().toString());
      expect(result.progress.length, 2);
      expect(result.progress[0].toMap().toString(), logs[0].toMap().toString());
      expect(result.tasks.length, 1);
      expect(result.tasks[0].toMap().toString(), task.toMap().toString());
    });

    test('writes the app id, version and export time', () {
      final root = parsed();
      expect(root['app'], 'little_by_little');
      expect(root['version'], 4);
      expect(root['exported_at'], DateTime(2026, 12, 18, 10).toIso8601String());
    });

    test('an empty backup round trips', () {
      final text = BackupCodec.encode(
        const BackupData(habits: [], progress: [], tasks: []),
      );
      final result = BackupCodec.decode(text);
      expect(result.habits.length, 0);
      expect(result.progress.length, 0);
      expect(result.tasks.length, 0);
    });

    test('tolerates whitespace around pasted text', () {
      expect(failureFor('\n  ${sample()}  \n'), null);
    });

    test('rejects text that is not JSON', () {
      expect(failureFor('hello there'), BackupCodec.notABackupMessage);
      expect(failureFor(''), BackupCodec.notABackupMessage);
    });

    test('rejects JSON that is not this app\'s backup', () {
      expect(failureFor('[]'), BackupCodec.notABackupMessage);
      expect(
        failureFor('{"app":"other_app","version":1}'),
        BackupCodec.notABackupMessage,
      );
      expect(
        failureFor('{"app":"little_by_little"}'),
        BackupCodec.notABackupMessage,
      );
    });

    test('rejects a backup from a newer version', () {
      final root = parsed()..['version'] = 5;
      expect(failureFor(jsonEncode(root)), BackupCodec.newerVersionMessage);
    });

    test('rejects a backup that is missing a list', () {
      final root = parsed()..remove('habits');
      expect(
        failureFor(jsonEncode(root)),
        'The backup is missing its "habits" list.',
      );
    });

    test('names the entry that could not be read', () {
      final root = parsed();
      (root['habits'] as List)[1]['tracking_type'] = 'nonsense';
      expect(
        failureFor(jsonEncode(root)),
        'Entry 2 in "habits" could not be read.',
      );

      final root2 = parsed();
      (root2['tasks'] as List)[0] = 'not an object';
      expect(
        failureFor(jsonEncode(root2)),
        'Entry 1 in "tasks" could not be read.',
      );
    });

    test('drops logs for habits that are not in the backup', () {
      final root = parsed();
      (root['progress'] as List).add({
        'habit_id': 'deleted-habit',
        'date': '2026-12-10',
        'is_completed': 1,
        'count': 0,
      });

      final result = BackupCodec.decode(jsonEncode(root));
      expect(result.progress.length, 2);
    });

    test('keeps undated tasks undated through a round trip', () {
      final undated = DailyTask(
        id: 't2',
        title: 'Someday: learn guitar',
        date: null,
        createdAt: DateTime(2026, 12, 17, 9),
      );
      final text = BackupCodec.encode(
        BackupData(
          habits: const [],
          progress: const [],
          tasks: [task, undated],
        ),
      );

      final result = BackupCodec.decode(text);

      expect(result.tasks.length, 2);
      expect(result.tasks[0].isUndated, false);
      expect(result.tasks[1].isUndated, true);
      expect(result.tasks[1].title, 'Someday: learn guitar');
    });

    test('writes an undated task with a null date', () {
      final undated = DailyTask(
        id: 't2',
        title: 'Someday',
        date: null,
        createdAt: DateTime(2026, 12, 17),
      );
      final root = jsonDecode(
        BackupCodec.encode(
          BackupData(habits: const [], progress: const [], tasks: [undated]),
        ),
      ) as Map<String, dynamic>;

      expect((root['tasks'] as List).single['date'], null);
    });

    test('still restores a version 1 backup', () {
      final root = parsed()..['version'] = 1;

      final result = BackupCodec.decode(jsonEncode(root));

      expect(result.habits.length, 2);
      expect(result.tasks.single.date, DateTime(2026, 12, 18));
    });

    test('round trips tags and which tasks have them', () {
      final work = Tag(
        id: 'work',
        name: 'Work',
        color: const Color(0xFF80B8CF),
        createdAt: DateTime(2026, 12, 1),
      );
      final home = Tag(
        id: 'home',
        name: 'Home',
        color: const Color(0xFFE8BE78),
        createdAt: DateTime(2026, 12, 2),
      );
      final tagged = task.copyWith(tagIds: ['work', 'home']);

      final result = BackupCodec.decode(
        BackupCodec.encode(
          BackupData(
            habits: const [],
            progress: const [],
            tasks: [tagged],
            tags: [work, home],
          ),
        ),
      );

      expect(result.tags.length, 2);
      expect(result.tags[0].toMap().toString(), work.toMap().toString());
      expect(result.tags[1].name, 'Home');
      expect(result.tasks.single.tagIds, ['work', 'home']);
    });

    test('drops tag ids that are not in the backup', () {
      final work = Tag(
        id: 'work',
        name: 'Work',
        color: const Color(0xFF80B8CF),
        createdAt: DateTime(2026, 12, 1),
      );
      final text = BackupCodec.encode(
        BackupData(
          habits: const [],
          progress: const [],
          tasks: [
            task.copyWith(tagIds: ['work', 'ghost']),
          ],
          tags: [work],
        ),
      );

      expect(BackupCodec.decode(text).tasks.single.tagIds, ['work']);
    });

    test('writes tags and each task\'s tag ids', () {
      final root = parsed();
      expect(root['tags'], isEmpty);
      expect((root['tasks'] as List).single['tag_ids'], isEmpty);
    });

    test('still restores a version 2 backup that has no tags', () {
      final root = parsed()
        ..['version'] = 2
        ..remove('tags');
      for (final t in root['tasks'] as List) {
        (t as Map).remove('tag_ids');
      }

      final result = BackupCodec.decode(jsonEncode(root));

      expect(result.tags, isEmpty);
      expect(result.tasks.single.tagIds, isEmpty);
      expect(result.habits.length, 2);
    });
  });
}
