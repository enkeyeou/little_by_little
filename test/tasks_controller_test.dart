import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/controllers/tasks_controller.dart';
import 'package:little_by_little/features/daily_tasks/data/datasources/daily_task_local_data_source.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';

class _FakeTasks extends DailyTaskLocalDataSource {
  bool fails = false;

  @override
  Future<List<DailyTask>> getTasksForDate(DateTime date) async {
    if (fails) throw Exception('database unavailable');
    return [];
  }

  @override
  Future<List<DailyTask>> getAllTasks() async => [];
}

void main() {
  final day = DateTime(2026, 6, 15);
  final next = DateTime(2026, 6, 16);

  test('records a failed load, and clears it on the next good one', () async {
    final source = _FakeTasks()..fails = true;
    final controller = TasksController(source, selectedDate: day);

    await controller.load();
    expect(controller.failed, isTrue);

    source.fails = false;
    await controller.load();
    expect(controller.failed, isFalse);
  });

  test('a new day moves on only from the old today', () async {
    final controller = TasksController(_FakeTasks(), selectedDate: day);

    await controller.startNewDay(day, next);
    expect(controller.selectedDate, next);

    await controller.startNewDay(day, DateTime(2026, 6, 17));
    expect(controller.selectedDate, next);
  });

  test('a load finishing after dispose does not throw', () async {
    final controller = TasksController(_FakeTasks(), selectedDate: day);

    final load = controller.load();
    controller.dispose();

    await expectLater(load, completes);
  });
}
