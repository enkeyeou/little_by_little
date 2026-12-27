import '../../features/habits/data/datasources/habit_local_data_source.dart';
import '../../features/habits/domain/models/habit.dart';
import 'data_controller.dart';

class HabitsController extends DataController {
  final HabitLocalDataSource _source;

  /// Screens hold on to this list, so it is changed in place.
  final List<Habit> habits = [];

  HabitsController(this._source);

  Future<void> load() async {
    try {
      final saved = await _source.getAllHabits();
      habits
        ..clear()
        ..addAll(saved);
      failed = false;
      notifyListeners();
    } catch (error, stackTrace) {
      markFailed('habits', error, stackTrace);
    }
  }

  Future<void> add(Habit habit) async {
    await _source.insertHabit(habit);
    habits.add(habit);
    notifyListeners();
  }

  Future<void> update(Habit habit) async {
    await _source.updateHabit(habit);
    final index = habits.indexWhere((item) => item.id == habit.id);
    if (index != -1) habits[index] = habit;
    notifyListeners();
  }

  /// Shows the new order straight away, then saves it.
  Future<void> reorder(List<Habit> ordered) async {
    habits
      ..clear()
      ..addAll([
        for (var i = 0; i < ordered.length; i++) ordered[i].withSortOrder(i),
      ]);
    notifyListeners();

    await _source.saveOrder([for (final habit in ordered) habit.id]);
  }

  /// Deletes a habit and returns a way to put it back, with its history.
  Future<Future<void> Function()?> delete(String id) async {
    final habit = habits.where((habit) => habit.id == id).firstOrNull;

    // Read before deleting, because deleting removes the history too.
    final history = await _source.getHistory(id);
    await _source.deleteHabit(id);

    habits.removeWhere((habit) => habit.id == id);
    notifyListeners();

    if (habit == null) return null;
    return () async {
      await _source.restoreHabit(habit, history);
      await load();
    };
  }
}
