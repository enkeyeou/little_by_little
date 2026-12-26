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
  bool fails = false;

  @override
  Future<List<Habit>> getAllHabits() async {
    if (fails) throw Exception('database unavailable');
    return [];
  }
}

class _FakeTasks extends DailyTaskLocalDataSource {
  bool fails = false;

  List<DailyTask> get _tasks => [
    DailyTask(
      id: 'a',
      title: 'Water the plants',
      date: DateTime.now(),
      createdAt: DateTime(2026, 12, 1),
    ),
  ];

  @override
  Future<List<DailyTask>> getTasksForDate(DateTime date) async {
    if (fails) throw Exception('database unavailable');
    return _tasks;
  }

  @override
  Future<List<DailyTask>> getAllTasks() async {
    if (fails) throw Exception('database unavailable');
    return _tasks;
  }
}

class _FakeTags extends TagLocalDataSource {
  bool fails = false;

  @override
  Future<List<Tag>> getAllTags() async {
    if (fails) throw Exception('database unavailable');
    return [];
  }
}

void main() {
  late _FakeHabits habits;
  late _FakeTasks tasks;
  late _FakeTags tags;

  setUp(() {
    habits = _FakeHabits();
    tasks = _FakeTasks();
    tags = _FakeTags();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: AppShell(
          habitDataSource: habits,
          dailyTaskDataSource: tasks,
          tagDataSource: tags,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openTasks(WidgetTester tester) async {
    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();
  }

  testWidgets('a failed habit load shows an error that can be retried', (
    tester,
  ) async {
    habits.fails = true;
    await pumpApp(tester);

    expect(find.text("Couldn't load your habits"), findsOneWidget);
    expect(find.text('Your habits'), findsNothing);

    // Still failing: the message stays.
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load your habits"), findsOneWidget);

    habits.fails = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load your habits"), findsNothing);
    expect(find.text('Your habits'), findsOneWidget);
  });

  testWidgets('a failed task load hides Add Task until a retry works', (
    tester,
  ) async {
    tasks.fails = true;
    await pumpApp(tester);
    await openTasks(tester);

    expect(find.text("Couldn't load your tasks"), findsOneWidget);
    expect(find.text('Add Task'), findsNothing);

    tasks.fails = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Water the plants'), findsOneWidget);
    expect(find.text('Add Task'), findsOneWidget);
  });

  testWidgets('failed tags show a banner without hiding tasks', (tester) async {
    tags.fails = true;
    await pumpApp(tester);
    await openTasks(tester);

    expect(find.text("Couldn't load your tags."), findsOneWidget);
    expect(find.text('Water the plants'), findsOneWidget);

    tags.fails = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load your tags."), findsNothing);
  });
}
