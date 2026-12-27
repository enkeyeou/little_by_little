import '../../features/daily_tasks/data/datasources/daily_task_local_data_source.dart';
import '../../features/daily_tasks/domain/models/daily_task.dart';
import 'data_controller.dart';

class TasksController extends DataController {
  final DailyTaskLocalDataSource _source;

  /// The tasks on [selectedDate], and every task.
  final List<DailyTask> dayTasks = [];
  final List<DailyTask> allTasks = [];

  DateTime selectedDate;

  /// Lets a slow, outdated load be ignored.
  int _requestId = 0;

  final DateTime Function() _clock;

  TasksController(
    this._source, {
    required this.selectedDate,
    DateTime Function() clock = DateTime.now,
  }) : _clock = clock;

  Future<void> load() async {
    final requestId = ++_requestId;

    try {
      final results = await Future.wait([
        _source.getTasksForDate(selectedDate),
        _source.getAllTasks(),
      ]);
      if (requestId != _requestId) return;

      dayTasks
        ..clear()
        ..addAll(results[0]);
      allTasks
        ..clear()
        ..addAll(results[1]);
      failed = false;
      notifyListeners();
    } catch (error, stackTrace) {
      if (requestId != _requestId) return;
      markFailed('tasks', error, stackTrace);
    }
  }

  Future<void> select(DateTime date) {
    selectedDate = date;
    notifyListeners();
    return load();
  }

  /// Moves on from "today" when a new day starts, so the Backlog is current.
  /// A date the person picked themselves is kept.
  Future<void> startNewDay(DateTime previous, DateTime today) {
    if (DailyTask.isSameDay(selectedDate, previous)) selectedDate = today;
    notifyListeners();
    return load();
  }

  Future<void> add(DailyTask task) async {
    await _source.insertTask(task);
    await load();
  }

  /// Saves a task. Completing a repeating one creates the next occurrence.
  Future<void> update(DailyTask task) async {
    final wasOpen = allTasks.any(
      (saved) => saved.id == task.id && !saved.isCompleted,
    );

    await _source.updateTask(task);
    await load();

    if (!wasOpen || !task.isCompleted) return;
    final next = task.nextOccurrence(today: _clock());
    if (next != null && !allTasks.any((saved) => saved.id == next.id)) {
      await add(next);
    }
  }

  /// Shows the new order straight away, so cards don't jump back while saving.
  Future<void> reorder(List<DailyTask> ordered) async {
    final byId = {for (final task in ordered) task.id: task};
    for (final list in [dayTasks, allTasks]) {
      for (var i = 0; i < list.length; i++) {
        list[i] = byId[list[i].id] ?? list[i];
      }
    }
    notifyListeners();

    await _source.saveOrder([for (final task in ordered) task.id]);
  }

  /// Deletes a task and returns a way to put it back, with its tags and
  /// position. Call [load] afterwards to refresh the lists.
  Future<Future<void> Function()?> delete(String id) async {
    final task = allTasks.where((task) => task.id == id).firstOrNull;
    await _source.deleteTask(id);

    if (task == null) return null;
    return () => add(task);
  }
}
