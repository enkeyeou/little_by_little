import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/presentation/screens/add_daily_task_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final day = DateTime(2026, 12, 18);

  DailyTask existing({DateTime? date}) => DailyTask(
    id: 'keep-me',
    title: 'Call the bank',
    description: 'Ask about the card',
    date: date,
    isPinned: true,
    createdAt: DateTime(2026, 12, 1),
  );

  /// Opens the form, runs [interact], and returns what the form saved.
  Future<DailyTask?> useForm(
    WidgetTester tester, {
    DailyTask? task,
    required Future<void> Function() interact,
  }) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    DailyTask? saved;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  saved = await Navigator.push<DailyTask>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AddDailyTaskScreen(
                        initialDate: day,
                        task: task,
                        onDelete: (_) {},
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await interact();
    await tester.pumpAndSettle();

    return saved;
  }

  Set<bool> selectedMode(WidgetTester tester) => tester
      .widget<SegmentedButton<bool>>(find.byType(SegmentedButton<bool>))
      .selected;

  group('Task date choice', () {
    testWidgets('a new task defaults to the given date', (tester) async {
      final saved = await useForm(
        tester,
        interact: () async {
          expect(selectedMode(tester), {true});
          expect(find.text('Scheduled for'), findsOneWidget);

          await tester.enterText(find.byType(TextField).first, 'Buy milk');
          await tester.tap(find.text('Add task'));
        },
      );

      expect(saved?.title, 'Buy milk');
      expect(saved?.date, day);
    });

    testWidgets('choosing No date saves an undated task', (tester) async {
      final saved = await useForm(
        tester,
        interact: () async {
          await tester.tap(find.text('No date'));
          await tester.pumpAndSettle();

          expect(find.text('Scheduled for'), findsNothing);
          expect(find.textContaining('Undated section'), findsOneWidget);

          await tester.enterText(find.byType(TextField).first, 'Learn guitar');
          await tester.tap(find.text('Add task'));
        },
      );

      expect(saved?.title, 'Learn guitar');
      expect(saved?.isUndated, true);
    });

    testWidgets('an undated task opens as No date', (tester) async {
      await useForm(
        tester,
        task: existing(date: null),
        interact: () async {
          expect(selectedMode(tester), {false});
          expect(find.text('Scheduled for'), findsNothing);
          expect(find.text('Edit task'), findsOneWidget);
        },
      );
    });

    testWidgets('an undated task can be given a date through editing', (
      tester,
    ) async {
      final saved = await useForm(
        tester,
        task: existing(date: null),
        interact: () async {
          await tester.tap(find.text('On a date'));
          await tester.pumpAndSettle();
          expect(find.text('Scheduled for'), findsOneWidget);

          await tester.tap(find.text('Save changes'));
        },
      );

      expect(saved?.id, 'keep-me');
      expect(saved?.date, day);
      expect(saved?.isUndated, false);
    });

    testWidgets('a dated task can be made undated without losing anything', (
      tester,
    ) async {
      final saved = await useForm(
        tester,
        task: existing(date: DateTime(2026, 12, 10)),
        interact: () async {
          expect(selectedMode(tester), {true});

          await tester.tap(find.text('No date'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Save changes'));
        },
      );

      expect(saved?.isUndated, true);
      expect(saved?.id, 'keep-me');
      expect(saved?.title, 'Call the bank');
      expect(saved?.description, 'Ask about the card');
      expect(saved?.isPinned, true);
      expect(saved?.createdAt, DateTime(2026, 12, 1));
    });

    testWidgets('still needs a title', (tester) async {
      final saved = await useForm(
        tester,
        interact: () async {
          await tester.tap(find.text('No date'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Add task'));
        },
      );

      expect(saved, isNull);
      expect(find.text('Please enter a task title.'), findsOneWidget);
    });

    testWidgets('the title error clears once a title is typed', (tester) async {
      await useForm(
        tester,
        interact: () async {
          await tester.tap(find.text('Add task'));
          await tester.pumpAndSettle();
          expect(find.text('Please enter a task title.'), findsOneWidget);
          expect(find.byType(SnackBar), findsNothing);

          await tester.enterText(find.byType(TextField).first, 'Buy milk');
          await tester.pumpAndSettle();
          expect(find.text('Please enter a task title.'), findsNothing);
        },
      );
    });
  });
}
