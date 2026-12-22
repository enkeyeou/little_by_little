import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/domain/task_filters.dart';

void main() {
  DailyTask task(String id, List<String> tags) => DailyTask(
    id: id,
    title: id,
    date: DateTime(2026, 12, 18),
    createdAt: DateTime(2026, 12, 1),
    tagIds: tags,
  );

  List<String> ids(List<DailyTask> tasks) => [for (final t in tasks) t.id];

  final tasks = [
    task('a', ['work']),
    task('b', ['home']),
    task('c', ['work', 'home']),
    task('d', const []),
  ];

  group('filterTasksByTags', () {
    test('keeps every task when nothing is selected', () {
      expect(ids(filterTasksByTags(tasks, {})), ['a', 'b', 'c', 'd']);
    });

    test('keeps tasks with the selected tag', () {
      expect(ids(filterTasksByTags(tasks, {'work'})), ['a', 'c']);
    });

    test('with several tags, keeps tasks that have any of them', () {
      expect(ids(filterTasksByTags(tasks, {'work', 'home'})), ['a', 'b', 'c']);
    });

    test('leaves out tasks with no tags while a filter is active', () {
      expect(ids(filterTasksByTags(tasks, {'work'})).contains('d'), false);
    });

    test('is empty when no task has the tag', () {
      expect(filterTasksByTags(tasks, {'school'}), isEmpty);
    });

    test('keeps the original order', () {
      final result = filterTasksByTags(tasks.reversed, {'work', 'home'});
      expect(ids(result), ['c', 'b', 'a']);
    });
  });
}
