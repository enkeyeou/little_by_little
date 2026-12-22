import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/core/utils/day_labels.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/domain/overdue_tasks.dart';

void main() {
  // 2026-12-18 is a Friday.
  final today = DateTime(2026, 12, 18);

  DailyTask task(
    String id,
    DateTime? date, {
    bool completed = false,
    bool pinned = false,
    DateTime? createdAt,
  }) {
    return DailyTask(
      id: id,
      title: id,
      date: date,
      isCompleted: completed,
      isPinned: pinned,
      createdAt: createdAt ?? DateTime(2026, 12, 1),
    );
  }

  List<String> ids(List<DailyTask> tasks) => [for (final t in tasks) t.id];

  group('overdueTasks', () {
    test('collects incomplete tasks from earlier days', () {
      final result = overdueTasks([
        task('yesterday', DateTime(2026, 12, 17)),
        task('last-month', DateTime(2026, 11, 3)),
      ], today: today);
      expect(ids(result), ['last-month', 'yesterday']);
    });

    test('leaves out completed, today and future tasks', () {
      final result = overdueTasks([
        task('done', DateTime(2026, 12, 10), completed: true),
        task('today', today),
        task('tomorrow', DateTime(2026, 12, 19)),
        task('next-year', DateTime(2027, 3, 1)),
        task('old', DateTime(2026, 12, 10)),
      ], today: today);
      expect(ids(result), ['old']);
    });

    test('ignores the time of day on both sides', () {
      final result = overdueTasks([
        task('late-yesterday', DateTime(2026, 12, 17, 23, 59)),
        task('early-today', DateTime(2026, 12, 18, 0, 1)),
      ], today: DateTime(2026, 12, 18, 15, 30));
      expect(ids(result), ['late-yesterday']);
    });

    test('orders the same day pinned first, then by creation time', () {
      final day = DateTime(2026, 12, 15);
      final result = overdueTasks([
        task('later', day, createdAt: DateTime(2026, 12, 2)),
        task('earlier', day, createdAt: DateTime(2026, 12, 1)),
        task('pinned', day, pinned: true, createdAt: DateTime(2026, 12, 3)),
      ], today: today);
      expect(ids(result), ['pinned', 'earlier', 'later']);
    });

    test('is empty when there is nothing overdue', () {
      expect(overdueTasks([], today: today), isEmpty);
      expect(overdueTasks([task('today', today)], today: today), isEmpty);
    });

    test('never treats an undated task as overdue', () {
      final result = overdueTasks([
        task('someday', null),
        task('old', DateTime(2026, 12, 10)),
      ], today: today);
      expect(ids(result), ['old']);
    });

    test('a task leaves the backlog once it is completed or moved', () {
      final original = task('a', DateTime(2026, 12, 10));
      expect(ids(overdueTasks([original], today: today)), ['a']);

      expect(
        overdueTasks([original.copyWith(isCompleted: true)], today: today),
        isEmpty,
      );
      expect(
        overdueTasks([original.copyWith(date: today)], today: today),
        isEmpty,
      );
      expect(
        overdueTasks([
          original.copyWith(date: DateTime(2026, 12, 25)),
        ], today: today),
        isEmpty,
      );
    });
  });

  group('describeOverdue', () {
    test('says Yesterday for one day ago', () {
      expect(
        describeOverdue(DateTime(2026, 12, 17), today: today),
        'Yesterday',
      );
    });

    test('shows the original date and how long ago otherwise', () {
      // 2026-12-14 is a Monday, four days before today.
      expect(
        describeOverdue(DateTime(2026, 12, 14), today: today),
        'Mon, Dec 14 · 4 days ago',
      );
    });

    test('includes the year for an earlier year', () {
      expect(
        describeOverdue(DateTime(2025, 12, 31), today: today),
        'Wed, Dec 31, 2025 · 352 days ago',
      );
    });
  });

  group('daysBetween', () {
    test('counts calendar days across month and year boundaries', () {
      expect(daysBetween(DateTime(2026, 12, 31), DateTime(2027, 1, 2)), 2);
      expect(daysBetween(DateTime(2026, 2, 27), DateTime(2026, 3, 1)), 2);
    });

    test('is zero for the same day and negative going backwards', () {
      expect(
        daysBetween(DateTime(2026, 12, 18, 1), DateTime(2026, 12, 18, 23)),
        0,
      );
      expect(daysBetween(DateTime(2026, 12, 18), DateTime(2026, 12, 15)), -3);
    });
  });
}
