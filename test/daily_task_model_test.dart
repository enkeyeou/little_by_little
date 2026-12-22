import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';

void main() {
  final created = DateTime(2026, 12, 1, 9, 30);

  DailyTask dated() => DailyTask(
    id: 'a',
    title: 'Call the bank',
    description: 'Ask about the card',
    date: DateTime(2026, 12, 18),
    isPinned: true,
    createdAt: created,
  );

  DailyTask undated() =>
      DailyTask(id: 'b', title: 'Someday', date: null, createdAt: created);

  group('DailyTask storage', () {
    test('writes the date as year-month-day', () {
      expect(dated().toMap()['date'], '2026-12-18');
    });

    test('writes an undated task with a null date', () {
      expect(undated().toMap()['date'], null);
      expect(undated().isUndated, true);
      expect(dated().isUndated, false);
    });

    test('round trips both kinds of task', () {
      for (final task in [dated(), undated()]) {
        final copy = DailyTask.fromMap(task.toMap());
        expect(copy.toMap().toString(), task.toMap().toString());
        expect(copy.isUndated, task.isUndated);
      }
    });

    test('reads rows saved before pinning existed', () {
      final map = dated().toMap()..remove('is_pinned');
      expect(DailyTask.fromMap(map).isPinned, false);
    });
  });

  group('DailyTask.copyWith', () {
    test('keeps the date when none is given', () {
      expect(dated().copyWith(title: 'New').date, DateTime(2026, 12, 18));
      expect(dated().copyWith(date: null).date, DateTime(2026, 12, 18));
    });

    test('changes the date', () {
      expect(
        dated().copyWith(date: DateTime(2027, 1, 5)).date,
        DateTime(2027, 1, 5),
      );
    });

    test('clearDate makes the task undated', () {
      final result = dated().copyWith(clearDate: true);
      expect(result.isUndated, true);
      expect(result.title, 'Call the bank');
    });

    test('gives an undated task a date', () {
      final result = undated().copyWith(date: DateTime(2026, 12, 20));
      expect(result.isUndated, false);
      expect(result.date, DateTime(2026, 12, 20));
    });

    test('never changes the id or creation time', () {
      final result = dated().copyWith(isCompleted: true, clearDate: true);
      expect(result.id, 'a');
      expect(result.createdAt, created);
    });
  });

  group('DailyTask tags', () {
    test('has no tags by default', () {
      expect(dated().tagIds, isEmpty);
    });

    test('keeps tag ids out of the database row', () {
      final task = dated().copyWith(tagIds: ['work']);
      expect(task.toMap().containsKey('tag_ids'), false);
    });

    test('includes tag ids in a backup entry and reads them back', () {
      final task = dated().copyWith(tagIds: ['work', 'home']);
      expect(task.toBackupMap()['tag_ids'], ['work', 'home']);
      expect(DailyTask.fromMap(task.toBackupMap()).tagIds, ['work', 'home']);
    });

    test('a database row reads as having no tags', () {
      expect(DailyTask.fromMap(dated().toMap()).tagIds, isEmpty);
    });

    test('copyWith keeps tags unless told otherwise', () {
      final task = dated().copyWith(tagIds: ['work']);
      expect(task.copyWith(title: 'New').tagIds, ['work']);
      expect(task.copyWith(tagIds: const []).tagIds, isEmpty);
    });
  });
}
