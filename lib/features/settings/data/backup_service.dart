import '../../daily_tasks/data/datasources/daily_task_local_data_source.dart';
import '../../daily_tasks/data/datasources/tag_local_data_source.dart';
import '../../habits/data/datasources/habit_local_data_source.dart';
import '../../habits/data/datasources/habit_progress_local_data_source.dart';
import '../domain/backup_codec.dart';

/// Reads everything out of the local database, and writes a backup back in.
class BackupService {
  final HabitLocalDataSource _habits;
  final HabitProgressLocalDataSource _progress;
  final DailyTaskLocalDataSource _tasks;
  final TagLocalDataSource _tags;

  BackupService({
    HabitLocalDataSource? habits,
    HabitProgressLocalDataSource? progress,
    DailyTaskLocalDataSource? tasks,
    TagLocalDataSource? tags,
  }) : _habits = habits ?? HabitLocalDataSource(),
       _progress = progress ?? HabitProgressLocalDataSource(),
       _tasks = tasks ?? DailyTaskLocalDataSource(),
       _tags = tags ?? TagLocalDataSource();

  Future<BackupData> collect() async {
    final habits = await _habits.getAllHabits();
    final progress = await _progress.getProgressForHabits([
      for (final habit in habits) habit.id,
    ]);
    final tasks = await _tasks.getAllTasks();
    final tags = await _tags.getAllTags();

    return BackupData(
      habits: habits,
      progress: progress,
      tasks: tasks,
      tags: tags,
    );
  }

  /// Merges [data] into the database. Items with the same id (or the same
  /// habit and date, for logs) are overwritten; nothing is deleted. Because it
  /// only overwrites, running it again after an interruption is safe.
  ///
  /// Tags go in before tasks, so each task's tags are linked to real tags.
  Future<void> restore(BackupData data) async {
    for (final habit in data.habits) {
      await _habits.insertHabit(habit);
    }
    await _progress.saveProgressBatch(data.progress);
    for (final tag in data.tags) {
      await _tags.insertTag(tag);
    }
    for (final task in data.tasks) {
      await _tasks.insertTask(task);
    }
  }
}
