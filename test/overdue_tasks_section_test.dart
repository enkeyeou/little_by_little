import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/presentation/screens/daily_tasks_screen.dart';
import 'package:little_by_little/features/daily_tasks/presentation/widgets/overdue_tasks_section.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(Widget child) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final threeDaysAgo = DateTime(today.year, today.month, today.day - 3);
  final yesterday = DateTime(today.year, today.month, today.day - 1);

  // Most overdue first, as `overdueTasks` would return them.
  final older = DailyTask(
    id: 'older',
    title: 'Call the bank',
    description: 'Ask about the card',
    date: threeDaysAgo,
    createdAt: DateTime(2026, 12, 1),
  );
  final recent = DailyTask(
    id: 'recent',
    title: 'Water the plants',
    date: yesterday,
    createdAt: DateTime(2026, 12, 2),
  );

  DailyTask? updated;
  String? deletedId;

  setUp(() {
    updated = null;
    deletedId = null;
  });

  Widget section({List<DailyTask>? tasks, bool canDelete = true}) {
    return OverdueTasksSection(
      tasks: tasks ?? [older, recent],
      today: today,
      onTaskUpdated: (task) => updated = task,
      onTaskTapped: (_) {},
      onTaskDeleted: canDelete ? (id) => deletedId = id : null,
    );
  }

  Future<void> expand(WidgetTester tester) async {
    await tester.tap(find.text('Backlog'));
    await tester.pumpAndSettle();
  }

  group('OverdueTasksSection', () {
    testWidgets('is hidden when nothing is overdue', (tester) async {
      await tester.pumpWidget(_host(section(tasks: const [])));

      expect(find.text('Backlog'), findsNothing);
      expect(find.byType(ExpansionTile), findsNothing);
    });

    testWidgets('starts collapsed and shows the count beside the title', (
      tester,
    ) async {
      await tester.pumpWidget(_host(section()));

      expect(find.text('Backlog'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Call the bank'), findsNothing);
    });

    testWidgets('expands to show tasks with their original dates', (
      tester,
    ) async {
      await tester.pumpWidget(_host(section()));
      await expand(tester);

      expect(find.text('Call the bank'), findsOneWidget);
      expect(find.text('Water the plants'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(find.textContaining('3 days ago'), findsOneWidget);
    });

    testWidgets('Move to today changes only the date', (tester) async {
      await tester.pumpWidget(_host(section()));
      await expand(tester);

      await tester.tap(find.text('Move to today').first);
      await tester.pump();

      expect(updated?.id, 'older');
      expect(updated?.date, today);
      expect(updated?.isCompleted, false);
    });

    testWidgets('Complete keeps the original date', (tester) async {
      await tester.pumpWidget(_host(section()));
      await expand(tester);

      await tester.tap(find.byTooltip('Mark as completed').first);
      await tester.pump();

      expect(updated?.id, 'older');
      expect(updated?.isCompleted, true);
      expect(updated?.date, threeDaysAgo);
    });

    testWidgets(
      'Reschedule opens a date picker and cancelling changes nothing',
      (tester) async {
        await tester.pumpWidget(_host(section()));
        await expand(tester);

        await tester.tap(find.text('Reschedule').first);
        await tester.pumpAndSettle();
        expect(find.byType(DatePickerDialog), findsOneWidget);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        expect(updated, isNull);
      },
    );

    testWidgets('Delete asks first, and only deletes once confirmed', (
      tester,
    ) async {
      await tester.pumpWidget(_host(section()));
      await expand(tester);

      await tester.tap(find.byTooltip('Delete task').first);
      await tester.pumpAndSettle();
      expect(find.text('Delete task?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(deletedId, isNull);

      await tester.tap(find.byTooltip('Delete task').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(deletedId, 'older');
    });

    testWidgets('has no delete button when deleting is not supported', (
      tester,
    ) async {
      await tester.pumpWidget(_host(section(canDelete: false)));
      await expand(tester);

      expect(find.byTooltip('Delete task'), findsNothing);
    });

    testWidgets('fits a narrow screen without overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_host(section()));
      await expand(tester);

      expect(find.text('Call the bank'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('DailyTasksScreen', () {
    Widget screen(List<DailyTask> allTasks) {
      return DailyTasksScreen(
        tasks: const [],
        allTasks: allTasks,
        selectedDate: today,
        onDateChanged: (_) {},
        onTaskUpdated: (_) {},
        onTaskTapped: (_) {},
      );
    }

    testWidgets('shows the Backlog only when something is overdue', (
      tester,
    ) async {
      await tester.pumpWidget(_host(screen([older])));
      expect(find.text('Backlog'), findsOneWidget);

      await tester.pumpWidget(_host(screen(const [])));
      expect(find.text('Backlog'), findsNothing);
    });

    testWidgets('does not count completed or current tasks as overdue', (
      tester,
    ) async {
      final doneOld = older.copyWith(isCompleted: true);
      final dueToday = recent.copyWith(date: today);

      await tester.pumpWidget(_host(screen([doneOld, dueToday])));

      expect(find.text('Backlog'), findsNothing);
    });
  });
}
