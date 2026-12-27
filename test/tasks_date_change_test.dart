import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/app_shell.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/daily_tasks/data/datasources/daily_task_local_data_source.dart';
import 'package:little_by_little/features/daily_tasks/data/datasources/tag_local_data_source.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/tag.dart';
import 'package:little_by_little/features/habits/data/datasources/habit_local_data_source.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:material_ui/material_ui.dart';

class _FakeHabits extends HabitLocalDataSource {
  @override
  Future<List<Habit>> getAllHabits() async => [];
}

class _FakeTags extends TagLocalDataSource {
  @override
  Future<List<Tag>> getAllTags() async => [];
}

/// One task on December 25, and a record of the dates asked for.
class _FakeTasks extends DailyTaskLocalDataSource {
  final List<DateTime> requested = [];

  final _task = DailyTask(
    id: 'a',
    title: 'Water the plants',
    date: DateTime(2026, 12, 25),
    createdAt: DateTime(2026, 12, 1),
  );

  @override
  Future<List<DailyTask>> getTasksForDate(DateTime date) async {
    requested.add(date);
    return DailyTask.isSameDay(date, _task.date) ? [_task] : [];
  }

  @override
  Future<List<DailyTask>> getAllTasks() async => [_task];
}

void main() {
  late DateTime now;
  late _FakeTasks tasks;

  setUp(() {
    now = DateTime(2026, 12, 25, 23, 59);
    tasks = _FakeTasks();
  });

  Future<void> pumpTasks(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: AppShell(
          habitDataSource: _FakeHabits(),
          dailyTaskDataSource: tasks,
          tagDataSource: _FakeTags(),
          clock: () => now,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();
  }

  Future<void> resume(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  testWidgets('resuming on a new day moves to today', (tester) async {
    await pumpTasks(tester);
    expect(find.text('Backlog'), findsNothing);

    now = DateTime(2026, 12, 26, 8);
    await resume(tester);

    expect(tasks.requested.last.day, 26);
    expect(find.text('Backlog'), findsOneWidget);
  });

  testWidgets('an app left open moves on after midnight', (tester) async {
    await pumpTasks(tester);

    now = DateTime(2026, 12, 26, 0, 1);
    await tester.pump(const Duration(minutes: 2));
    await tester.pumpAndSettle();

    expect(tasks.requested.last.day, 26);
    expect(find.text('Backlog'), findsOneWidget);
  });

  testWidgets('a date the person picked is kept', (tester) async {
    await pumpTasks(tester);

    // Back one week.
    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pumpAndSettle();

    now = DateTime(2026, 12, 26, 8);
    await resume(tester);

    expect(tasks.requested.last.day, 18);
  });
}
