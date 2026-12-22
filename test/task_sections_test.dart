import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/domain/task_sections.dart';

void main() {
  // 2026-12-18 is a Friday.
  final today = DateTime(2026, 12, 18);

  DailyTask task(
    String id,
    DateTime? date, {
    bool completed = false,
    bool pinned = false,
    int created = 1,
  }) {
    return DailyTask(
      id: id,
      title: id,
      date: date,
      isCompleted: completed,
      isPinned: pinned,
      createdAt: DateTime(2026, 12, created),
    );
  }

  List<String> ids(List<DailyTask> tasks) => [for (final t in tasks) t.id];

  group('buildTaskSections', () {
    test(
      'orders today, tomorrow, upcoming soonest first, then past newest first',
      () {
        final sections = buildTaskSections([
          task('past-old', DateTime(2026, 12, 1)),
          task('upcoming-far', DateTime(2026, 12, 25)),
          task('today', today),
          task('past-recent', DateTime(2026, 12, 17)),
          task('tomorrow', DateTime(2026, 12, 19)),
          task('upcoming-near', DateTime(2026, 12, 20)),
          task('past-mid', DateTime(2026, 12, 10)),
        ], today: today);

        expect(
          [for (final s in sections) s.label],
          [
            'Today',
            'Tomorrow',
            'Sun, Dec 20',
            'Fri, Dec 25',
            'Yesterday',
            'Thu, Dec 10',
            'Tue, Dec 1',
          ],
        );
        expect(
          [for (final s in sections) s.daysFromToday],
          [0, 1, 2, 7, -1, -8, -17],
        );
        expect(
          [for (final s in sections) s.kind],
          [
            TaskSectionKind.today,
            TaskSectionKind.tomorrow,
            TaskSectionKind.upcoming,
            TaskSectionKind.upcoming,
            TaskSectionKind.past,
            TaskSectionKind.past,
            TaskSectionKind.past,
          ],
        );
      },
    );

    test('groups tasks that share a date, ignoring time of day', () {
      final sections = buildTaskSections([
        task('a', DateTime(2026, 12, 20, 8)),
        task('b', DateTime(2026, 12, 20, 22)),
      ], today: today);

      expect(sections.length, 1);
      expect(ids(sections.single.tasks), ['a', 'b']);
    });

    test('puts active tasks first (pinned first), completed last', () {
      final sections = buildTaskSections([
        task('done', today, completed: true, created: 1),
        task('plain-new', today, created: 4),
        task('pinned', today, pinned: true, created: 5),
        task('plain-old', today, created: 2),
      ], today: today);

      expect(ids(sections.single.tasks), [
        'pinned',
        'plain-old',
        'plain-new',
        'done',
      ]);
    });

    test('keeps completed tasks under their original date', () {
      final sections = buildTaskSections([
        task('old-done', DateTime(2026, 12, 10), completed: true),
      ], today: today);

      expect(sections.single.label, 'Thu, Dec 10');
      expect(ids(sections.single.tasks), ['old-done']);
    });

    test('leaves undated tasks out', () {
      final sections = buildTaskSections([
        task('someday', null),
        task('today', today),
      ], today: today);

      expect(sections.length, 1);
      expect(ids(sections.single.tasks), ['today']);
    });

    test('counts what is still remaining in a section', () {
      final sections = buildTaskSections([
        task('a', today),
        task('b', today, completed: true),
        task('c', today),
      ], today: today);

      expect(sections.single.remaining, 2);
      expect(sections.single.tasks.length, 3);
    });

    test('is empty when there are no dated tasks', () {
      expect(buildTaskSections([], today: today), isEmpty);
      expect(buildTaskSections([task('x', null)], today: today), isEmpty);
    });

    test('labels a later year with the year', () {
      final sections = buildTaskSections([
        task('next-year', DateTime(2027, 1, 5)),
      ], today: today);
      expect(sections.single.label, 'Tue, Jan 5, 2027');
    });
  });

  group('describeTaskDay', () {
    test('says Tomorrow across a month boundary', () {
      expect(
        describeTaskDay(DateTime(2027, 1, 1), today: DateTime(2026, 12, 31)),
        'Tomorrow',
      );
    });

    test('says Today and Yesterday like the rest of the app', () {
      expect(describeTaskDay(today, today: today), 'Today');
      expect(
        describeTaskDay(DateTime(2026, 12, 17), today: today),
        'Yesterday',
      );
    });
  });

  group('undatedTasks', () {
    test('returns only undated tasks, active first then completed', () {
      final result = undatedTasks([
        task('dated', today),
        task('done', null, completed: true, created: 1),
        task('pinned', null, pinned: true, created: 5),
        task('plain', null, created: 2),
      ]);

      expect(ids(result), ['pinned', 'plain', 'done']);
    });

    test('is empty when every task has a date', () {
      expect(undatedTasks([task('a', today)]), isEmpty);
    });
  });
}
