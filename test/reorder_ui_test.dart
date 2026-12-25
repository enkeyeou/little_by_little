import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/presentation/screens/daily_tasks_screen.dart';
import 'package:little_by_little/features/habits/data/datasources/habit_progress_local_data_source.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/habits/domain/models/habit_progress.dart';
import 'package:little_by_little/features/home/presentation/screens/home_screen.dart';
import 'package:material_ui/material_ui.dart';

class _EmptyProgressSource extends HabitProgressLocalDataSource {
  @override
  Future<List<HabitProgress>> getProgressForHabits(
    List<String> habitIds,
  ) async => [];
}

void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  DailyTask task(String id, int minute, {bool completed = false}) => DailyTask(
    id: id,
    title: 'Task $id',
    date: today,
    isCompleted: completed,
    createdAt: DateTime(2026, 12, 1, 9, minute),
  );

  Habit habit(String id) => Habit(
    id: id,
    name: 'Habit $id',
    emoji: '',
    color: const Color(0xFF80CFA0),
    trackingType: TrackingType.completion,
    scheduleType: HabitScheduleType.everyDay,
    createdAt: today,
  );

  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    Size size = const Size(800, 2000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(body: screen),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Drags a handle well past the other rows.
  Future<void> dragDown(WidgetTester tester, String key) async {
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(ValueKey(key))),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 300));
    await tester.pumpAndSettle();
    await gesture.up();
    await tester.pumpAndSettle();
  }

  Widget tasksScreen(
    List<DailyTask> tasks, {
    required ValueChanged<List<DailyTask>> onReordered,
    ValueChanged<DailyTask>? onTapped,
  }) {
    return DailyTasksScreen(
      tasks: tasks,
      allTasks: tasks,
      selectedDate: today,
      onDateChanged: (_) {},
      onTaskUpdated: (_) {},
      onTaskTapped: onTapped ?? (_) {},
      onTasksReordered: onReordered,
    );
  }

  group('reordering tasks', () {
    testWidgets('dragging a card in the List View reports the new order', (
      tester,
    ) async {
      List<DailyTask>? result;
      await pump(
        tester,
        tasksScreen([
          task('a', 0),
          task('b', 1),
        ], onReordered: (tasks) => result = tasks),
      );
      await tester.tap(find.text('List'));
      await tester.pumpAndSettle();

      await dragDown(tester, 'drag-task-a');

      expect(result?.map((task) => task.id), ['b', 'a']);
    });

    testWidgets('completed tasks and lone tasks have no handle', (
      tester,
    ) async {
      await pump(
        tester,
        tasksScreen([
          task('a', 0),
          task('done', 1, completed: true),
        ], onReordered: (_) {}),
      );

      expect(find.byKey(const ValueKey('drag-task-a')), findsNothing);
      expect(find.byKey(const ValueKey('drag-task-done')), findsNothing);
    });

    testWidgets('tapping a handle does not open the task', (tester) async {
      DailyTask? tapped;
      await pump(
        tester,
        tasksScreen(
          [task('a', 0), task('b', 1)],
          onReordered: (_) {},
          onTapped: (task) => tapped = task,
        ),
      );

      await tester.tap(find.byKey(const ValueKey('drag-task-a')));
      await tester.pumpAndSettle();

      expect(tapped, null);
    });

    testWidgets('handles fit a narrow screen', (tester) async {
      await pump(
        tester,
        tasksScreen([task('a', 0), task('b', 1)], onReordered: (_) {}),
        size: const Size(320, 2000),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('reordering habits', () {
    testWidgets('dragging a habit reports the new order', (tester) async {
      List<Habit>? result;
      await pump(
        tester,
        HomeScreen(
          habits: [habit('a'), habit('b'), habit('c')],
          progressDataSource: _EmptyProgressSource(),
          onHabitsReordered: (habits) => result = habits,
        ),
      );

      await dragDown(tester, 'drag-habit-a');

      expect(result?.map((habit) => habit.id), ['b', 'c', 'a']);
    });

    testWidgets('no handles without a reorder callback', (tester) async {
      await pump(
        tester,
        HomeScreen(
          habits: [habit('a'), habit('b')],
          progressDataSource: _EmptyProgressSource(),
        ),
      );

      expect(find.byKey(const ValueKey('drag-habit-a')), findsNothing);
    });
  });
}
