import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/presentation/screens/daily_tasks_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final today = DateTime(2026, 6, 15);
  late List<String> deleted;

  Future<void> pumpCalendar(WidgetTester tester, {bool completed = false}) {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    deleted = [];

    final task = DailyTask(
      id: 'a',
      title: 'Water the plants',
      date: today,
      createdAt: today,
      isCompleted: completed,
    );

    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: DailyTasksScreen(
            clock: () => today,
            tasks: [task],
            allTasks: [task],
            selectedDate: today,
            onDateChanged: (_) {},
            onTaskUpdated: (_) {},
            onTaskTapped: (_) {},
            onTaskDeleted: deleted.add,
          ),
        ),
      ),
    );
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('deletes an open task after confirming', (tester) async {
    await pumpCalendar(tester);

    await tapAndSettle(tester, find.byTooltip('Delete task'));
    expect(deleted, isEmpty);
    await tapAndSettle(tester, find.text('Delete'));

    expect(deleted, ['a']);
  });

  testWidgets('deletes a task in Completed', (tester) async {
    await pumpCalendar(tester, completed: true);

    await tapAndSettle(tester, find.text('Completed'));
    await tapAndSettle(tester, find.byTooltip('Delete task'));
    await tapAndSettle(tester, find.text('Delete'));

    expect(deleted, ['a']);
  });
}
