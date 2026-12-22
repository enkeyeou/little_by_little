import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/domain/task_sections.dart';
import 'package:little_by_little/features/daily_tasks/presentation/screens/daily_tasks_screen.dart';
import 'package:little_by_little/features/daily_tasks/presentation/widgets/daily_task_calendar.dart';
import 'package:little_by_little/features/daily_tasks/presentation/widgets/task_list_view.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(Widget screen) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    home: Scaffold(body: screen),
  );
}

void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  DateTime daysFromToday(int days) =>
      DateTime(today.year, today.month, today.day + days);

  DailyTask task(
    String id,
    String title,
    DateTime? date, {
    bool completed = false,
  }) {
    return DailyTask(
      id: id,
      title: title,
      date: date,
      isCompleted: completed,
      createdAt: DateTime(2026, 12, 1),
    );
  }

  DailyTask? updated;
  String? deletedId;

  setUp(() {
    updated = null;
    deletedId = null;
  });

  /// A tall window, so everything is on screen and can be tapped.
  Future<void> pumpScreen(
    WidgetTester tester,
    List<DailyTask> allTasks, {
    Size size = const Size(800, 3000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(
        DailyTasksScreen(
          tasks: const [],
          allTasks: allTasks,
          selectedDate: today,
          onDateChanged: (_) {},
          onTaskUpdated: (task) => updated = task,
          onTaskTapped: (_) {},
          onTaskDeleted: (id) => deletedId = id,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> showList(WidgetTester tester) async {
    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, String sectionTitle) async {
    await tester.tap(find.text(sectionTitle));
    await tester.pumpAndSettle();
  }

  group('view toggle', () {
    testWidgets('starts on the calendar and switches both ways', (
      tester,
    ) async {
      await pumpScreen(tester, [task('a', 'Pay rent', today)]);

      expect(find.byType(DailyTaskCalendar), findsOneWidget);
      expect(find.byType(TaskListView), findsNothing);

      await showList(tester);
      expect(find.byType(TaskListView), findsOneWidget);
      expect(find.byType(DailyTaskCalendar), findsNothing);

      await tester.tap(find.text('Calendar'));
      await tester.pumpAndSettle();
      expect(find.byType(DailyTaskCalendar), findsOneWidget);
      expect(find.byType(TaskListView), findsNothing);
    });
  });

  group('List View', () {
    testWidgets('groups tasks under Today and Tomorrow', (tester) async {
      await pumpScreen(tester, [
        task('t', 'Pay rent', today),
        task('n', 'Book flights', daysFromToday(1)),
      ]);
      await showList(tester);

      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Tomorrow'), findsOneWidget);
      expect(find.text('Pay rent'), findsOneWidget);
      expect(find.text('Book flights'), findsOneWidget);
    });

    testWidgets('keeps completed tasks under their original date', (
      tester,
    ) async {
      await pumpScreen(tester, [
        task('d', 'Finished chore', daysFromToday(-3), completed: true),
      ]);
      await showList(tester);

      // Older days start collapsed under "Earlier".
      expect(find.text('Earlier'), findsOneWidget);
      expect(find.text('Finished chore'), findsNothing);

      await open(tester, 'Earlier');

      expect(find.text('Finished chore'), findsOneWidget);
      expect(
        find.text(describeTaskDay(daysFromToday(-3), today: today)),
        findsOneWidget,
      );
    });

    testWidgets('lets you complete a task straight from the list', (
      tester,
    ) async {
      await pumpScreen(tester, [task('a', 'Pay rent', today)]);
      await showList(tester);

      await tester.tap(find.byTooltip('Mark as completed'));
      await tester.pump();

      expect(updated?.id, 'a');
      expect(updated?.isCompleted, true);
    });

    testWidgets('deletes a task only after confirming', (tester) async {
      await pumpScreen(tester, [task('a', 'Pay rent', today)]);
      await showList(tester);

      await tester.tap(find.byTooltip('Delete task'));
      await tester.pumpAndSettle();
      expect(find.text('Delete task?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(deletedId, isNull);

      await tester.tap(find.byTooltip('Delete task'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(deletedId, 'a');
    });

    testWidgets('pages through older days inside Earlier', (tester) async {
      // Nine separate past days: one is Yesterday, eight are Earlier.
      await pumpScreen(tester, [
        for (var i = 1; i <= 9; i++)
          task('p$i', 'Past task $i', daysFromToday(-i)),
      ]);
      await showList(tester);

      await open(tester, 'Earlier');

      // Seven earlier days are shown at first.
      expect(find.text('Past task 8'), findsOneWidget);
      expect(find.text('Past task 9'), findsNothing);

      await tester.tap(find.text('Show earlier days'));
      await tester.pumpAndSettle();

      expect(find.text('Past task 9'), findsOneWidget);
      expect(find.text('Show earlier days'), findsNothing);
    });

    testWidgets('says so when there is nothing to list', (tester) async {
      await pumpScreen(tester, const []);
      await showList(tester);

      expect(find.text('Nothing on your list yet.'), findsOneWidget);
    });

    testWidgets('explains when only undated tasks exist', (tester) async {
      await pumpScreen(tester, [task('u', 'Someday', null)]);
      await showList(tester);

      expect(find.text('No dated tasks yet'), findsOneWidget);
      expect(find.text('Undated'), findsOneWidget);
    });

    testWidgets('fits a narrow screen without overflow', (tester) async {
      await pumpScreen(tester, [
        task('t', 'Pay rent', today),
        task('p', 'Old errand', daysFromToday(-2)),
        task('u', 'Someday', null),
      ], size: const Size(320, 3000));
      await showList(tester);

      await open(tester, 'Undated');
      await open(tester, 'Earlier');

      expect(find.text('Someday'), findsOneWidget);
      expect(find.text('Old errand'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('List View order and collapsing', () {
    testWidgets('puts Undated right after Today and Tomorrow', (tester) async {
      await pumpScreen(tester, [
        task('t', 'Pay rent', today),
        task('n', 'Book flights', daysFromToday(1)),
        task('f', 'Plan trip', daysFromToday(4)),
        task('y', 'Old errand', daysFromToday(-1)),
        task('u', 'Someday', null),
      ]);
      await showList(tester);

      double top(String text) => tester.getTopLeft(find.text(text)).dy;

      expect(top('Book flights'), greaterThan(top('Pay rent')));
      expect(top('Undated'), greaterThan(top('Book flights')));
      expect(top('Plan trip'), greaterThan(top('Undated')));
      expect(top('Yesterday'), greaterThan(top('Plan trip')));
    });

    testWidgets(
      'Yesterday and Earlier start collapsed with an unfinished count',
      (tester) async {
        await pumpScreen(tester, [
          task('y', 'Old errand', daysFromToday(-1)),
          task('e', 'Older errand', daysFromToday(-4)),
        ]);
        await showList(tester);

        expect(find.text('Yesterday'), findsOneWidget);
        expect(find.text('Earlier'), findsOneWidget);
        expect(find.text('1 unfinished'), findsNWidgets(2));
        expect(find.text('Old errand'), findsNothing);
        expect(find.text('Older errand'), findsNothing);
      },
    );

    testWidgets('Yesterday opens and closes when tapped', (tester) async {
      await pumpScreen(tester, [task('y', 'Old errand', daysFromToday(-1))]);
      await showList(tester);

      await open(tester, 'Yesterday');
      expect(find.text('Old errand'), findsOneWidget);

      await open(tester, 'Yesterday');
      expect(find.text('Old errand'), findsNothing);
    });

    testWidgets('Earlier groups older days under their own dates', (
      tester,
    ) async {
      await pumpScreen(tester, [
        task('a', 'Two days ago', daysFromToday(-2)),
        task('b', 'Five days ago', daysFromToday(-5)),
      ]);
      await showList(tester);

      await open(tester, 'Earlier');

      expect(find.text('Two days ago'), findsOneWidget);
      expect(find.text('Five days ago'), findsOneWidget);
      expect(
        find.text(describeTaskDay(daysFromToday(-2), today: today)),
        findsOneWidget,
      );
      expect(
        find.text(describeTaskDay(daysFromToday(-5), today: today)),
        findsOneWidget,
      );
    });

    testWidgets('tasks inside Yesterday can still be completed', (
      tester,
    ) async {
      await pumpScreen(tester, [task('y', 'Old errand', daysFromToday(-1))]);
      await showList(tester);

      await open(tester, 'Yesterday');
      await tester.tap(find.byTooltip('Mark as completed'));
      await tester.pump();

      expect(updated?.id, 'y');
      expect(updated?.isCompleted, true);
    });

    testWidgets('shows nothing extra when there are no past days', (
      tester,
    ) async {
      await pumpScreen(tester, [task('t', 'Pay rent', today)]);
      await showList(tester);

      expect(find.text('Yesterday'), findsNothing);
      expect(find.text('Earlier'), findsNothing);
    });
  });

  group('Undated section', () {
    final undatedTasks = [
      task('u1', 'Learn guitar', null),
      task('u2', 'Sort photos', null, completed: true),
    ];

    testWidgets('is collapsed by default and shows how many there are', (
      tester,
    ) async {
      await pumpScreen(tester, undatedTasks);
      await showList(tester);

      expect(find.text('Undated'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Learn guitar'), findsNothing);
    });

    testWidgets('expands and collapses when tapped', (tester) async {
      await pumpScreen(tester, undatedTasks);
      await showList(tester);

      await open(tester, 'Undated');
      expect(find.text('Learn guitar'), findsOneWidget);
      expect(find.text('Sort photos'), findsOneWidget);

      await open(tester, 'Undated');
      expect(find.text('Learn guitar'), findsNothing);
    });

    testWidgets('is also available in the calendar view', (tester) async {
      await pumpScreen(tester, undatedTasks);

      expect(find.byType(DailyTaskCalendar), findsOneWidget);
      expect(find.text('Undated'), findsOneWidget);

      await open(tester, 'Undated');
      expect(find.text('Learn guitar'), findsOneWidget);
    });

    testWidgets('is hidden when every task has a date', (tester) async {
      await pumpScreen(tester, [task('a', 'Pay rent', today)]);

      expect(find.text('Undated'), findsNothing);

      await showList(tester);
      expect(find.text('Undated'), findsNothing);
    });

    testWidgets('undated tasks are never shown as overdue', (tester) async {
      await pumpScreen(tester, undatedTasks);

      expect(find.text('Backlog'), findsNothing);
    });

    testWidgets("Add to today gives the task today's date", (tester) async {
      await pumpScreen(tester, [task('u1', 'Learn guitar', null)]);
      await open(tester, 'Undated');

      await tester.tap(find.text('Add to today'));
      await tester.pump();

      expect(updated?.id, 'u1');
      expect(updated?.date, today);
      expect(updated?.isUndated, false);
    });

    testWidgets(
      'Schedule opens a date picker, and cancelling changes nothing',
      (tester) async {
        await pumpScreen(tester, [task('u1', 'Learn guitar', null)]);
        await open(tester, 'Undated');

        await tester.tap(find.text('Schedule'));
        await tester.pumpAndSettle();
        expect(find.byType(DatePickerDialog), findsOneWidget);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(updated, isNull);
      },
    );

    testWidgets('finished undated tasks have no scheduling buttons', (
      tester,
    ) async {
      await pumpScreen(tester, [
        task('u2', 'Sort photos', null, completed: true),
      ]);
      await open(tester, 'Undated');

      expect(find.text('Sort photos'), findsOneWidget);
      expect(find.text('Add to today'), findsNothing);
      expect(find.text('Schedule'), findsNothing);
    });

    testWidgets('open undated tasks can be pinned', (tester) async {
      await pumpScreen(tester, [task('u1', 'Learn guitar', null)]);
      await open(tester, 'Undated');

      await tester.tap(find.byTooltip('Pin task'));
      await tester.pump();

      expect(updated?.isPinned, true);
      expect(updated?.isUndated, true);
    });

    testWidgets('tasks can be completed and deleted from the section', (
      tester,
    ) async {
      await pumpScreen(tester, [task('u1', 'Learn guitar', null)]);
      await open(tester, 'Undated');

      await tester.tap(find.byTooltip('Mark as completed'));
      await tester.pump();
      expect(updated?.id, 'u1');
      expect(updated?.isCompleted, true);
      expect(updated?.isUndated, true);

      await tester.tap(find.byTooltip('Delete task'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(deletedId, 'u1');
    });
  });
}
