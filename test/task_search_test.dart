import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/domain/task_search.dart';
import 'package:little_by_little/features/daily_tasks/presentation/screens/daily_tasks_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final today = DateTime(2026, 6, 15);

  DailyTask task(String title, {DateTime? date, String description = ''}) =>
      DailyTask(
        id: title,
        title: title,
        description: description,
        date: date,
        createdAt: today,
      );

  final tasks = [
    task('Buy milk', date: DateTime(2026, 6, 1)),
    task('Call Sam', date: today, description: 'About the MILK order'),
    task('Milk the idea'),
    task('Water plants', date: today),
  ];

  test('matches title or description, undated then newest first', () {
    expect(searchTasks(tasks, ' milk ').map((task) => task.title), [
      'Milk the idea',
      'Call Sam',
      'Buy milk',
    ]);
    expect(searchTasks(tasks, '  '), isEmpty);
  });

  testWidgets('searches the List view and clears', (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: DailyTasksScreen(
            clock: () => today,
            tasks: const [],
            allTasks: tasks,
            selectedDate: today,
            onDateChanged: (_) {},
            onTaskUpdated: (_) {},
            onTaskTapped: (_) {},
          ),
        ),
      ),
    );
    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'milk');
    await tester.pumpAndSettle();
    expect(find.text('Buy milk'), findsOneWidget);
    expect(find.text('Water plants'), findsNothing);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Water plants'), findsOneWidget);
  });
}
