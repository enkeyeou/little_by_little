import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/presentation/screens/daily_tasks_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the last task can scroll above the Add Task button', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final today = DateTime.now();
    final tasks = [
      for (var i = 0; i < 12; i++)
        DailyTask(id: '$i', title: 'Task $i', date: today, createdAt: today),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {},
            icon: const Icon(Icons.add),
            label: const Text('Add Task'),
          ),
          body: DailyTasksScreen(
            tasks: tasks,
            allTasks: tasks,
            selectedDate: today,
            onDateChanged: (_) {},
            onTaskUpdated: (_) {},
            onTaskTapped: (_) {},
            onTaskDeleted: (_) {},
          ),
        ),
      ),
    );
    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();

    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -5000),
    );
    await tester.pumpAndSettle();

    expect(
      tester.getBottomLeft(find.byTooltip('Delete task').last).dy,
      lessThanOrEqualTo(
        tester.getTopLeft(find.byType(FloatingActionButton)).dy,
      ),
    );
  });
}
