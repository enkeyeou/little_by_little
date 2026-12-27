import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/controllers/tasks_controller.dart';
import 'package:little_by_little/features/daily_tasks/data/datasources/daily_task_local_data_source.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';

class _FakeTasks extends DailyTaskLocalDataSource {
  final Map<String, DailyTask> stored = {};

  @override
  Future<List<DailyTask>> getTasksForDate(DateTime date) async => [];

  @override
  Future<List<DailyTask>> getAllTasks() async => stored.values.toList();

  @override
  Future<void> insertTask(DailyTask task) async => stored[task.id] = task;

  @override
  Future<void> updateTask(DailyTask task) async => stored[task.id] = task;
}

void main() {
  final today = DateTime(2026, 6, 15);

  DailyTask task(TaskRepeat? repeat, {DateTime? date}) => DailyTask(
    id: 'a',
    title: 'Water plants',
    date: date ?? today,
    createdAt: today,
    repeat: repeat,
  );

  test('the next date follows the repeat and is never in the past', () {
    expect(
      task(TaskRepeat.daily).nextOccurrence(today: today)!.date,
      DateTime(2026, 6, 16),
    );
    // Due on Monday the 1st and done two weeks late.
    expect(
      task(
        TaskRepeat.weekly,
        date: DateTime(2026, 6, 1),
      ).nextOccurrence(today: today)!.date,
      today,
    );
    expect(task(null).nextOccurrence(today: today), isNull);
    expect(task(TaskRepeat.none).nextOccurrence(today: today), isNull);
  });

  test('completing creates the next occurrence only once', () async {
    final source = _FakeTasks();
    final controller = TasksController(
      source,
      selectedDate: today,
      clock: () => today,
    );
    final original = task(TaskRepeat.daily);
    await controller.add(original);

    await controller.update(original.copyWith(isCompleted: true));
    await controller.update(original);
    await controller.update(original.copyWith(isCompleted: true));

    expect(source.stored.keys, ['a', 'a@2026-06-16']);
    expect(source.stored['a@2026-06-16']!.isCompleted, isFalse);
    expect(source.stored['a@2026-06-16']!.repeat, TaskRepeat.daily);
  });

  test('the repeat setting is saved', () {
    final restored = DailyTask.fromMap(task(TaskRepeat.weekly).toMap());

    expect(restored.repeat, TaskRepeat.weekly);
  });
}
