import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/presentation/widgets/task_list_view.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final today = DateTime(2026, 6, 15);

  // Two tasks on one day, which is enough to make them draggable.
  List<DailyTask> tasksOn(DateTime date) => [
    for (final title in ['First', 'Second'])
      DailyTask(id: title, title: title, date: date, createdAt: date),
  ];

  for (final (section, date) in [
    ('Yesterday', DateTime(2026, 6, 14)),
    ('Earlier', DateTime(2026, 6, 10)),
  ]) {
    testWidgets('opens $section with draggable tasks', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: TaskListView(
                allTasks: tasksOn(date),
                today: today,
                onTaskUpdated: (_) {},
                onTaskTapped: (_) {},
                onReorder: (_) {},
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text(section));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('First'), findsOneWidget);
      expect(find.text('Second'), findsOneWidget);
    });
  }
}
