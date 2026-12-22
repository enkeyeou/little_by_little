import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/tag.dart';
import 'package:little_by_little/features/daily_tasks/presentation/screens/add_daily_task_screen.dart';
import 'package:little_by_little/features/daily_tasks/presentation/widgets/tag_chip.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final day = DateTime(2026, 12, 18);

  final work = Tag(
    id: 'work',
    name: 'Work',
    color: const Color(0xFF80B8CF),
    createdAt: DateTime(2026, 12, 1),
  );
  final home = Tag(
    id: 'home',
    name: 'Home',
    color: const Color(0xFFE8BE78),
    createdAt: DateTime(2026, 12, 2),
  );

  DailyTask existing({List<String> tags = const []}) => DailyTask(
    id: 'keep-me',
    title: 'Call the bank',
    date: day,
    createdAt: DateTime(2026, 12, 1),
    tagIds: tags,
  );

  /// The calls made to create tags, in order.
  final created = <({String name, Color color})>[];

  Future<Tag?> fakeCreateTag(String name, Color color) async {
    created.add((name: name, color: color));
    return Tag(
      id: 'new-${created.length}',
      name: name,
      color: color,
      createdAt: DateTime(2026, 12, 20),
    );
  }

  setUp(created.clear);

  /// Opens the form, runs [interact], and returns what the form saved.
  Future<DailyTask?> useForm(
    WidgetTester tester, {
    DailyTask? task,
    List<Tag> tags = const [],
    bool canCreate = true,
    required Future<void> Function() interact,
  }) async {
    tester.view.physicalSize = const Size(800, 3000);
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
                        tags: tags,
                        onCreateTag: canCreate ? fakeCreateTag : null,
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

  Future<void> addTitle(WidgetTester tester, String title) async {
    await tester.enterText(find.byType(TextField).first, title);
  }

  Finder chip(String name) => find.widgetWithText(TagSelectChip, name);

  group('choosing tags for a task', () {
    testWidgets('a task needs no tag', (tester) async {
      final saved = await useForm(
        tester,
        tags: [work, home],
        interact: () async {
          await addTitle(tester, 'Buy milk');
          await tester.tap(find.text('Add Task'));
        },
      );

      expect(saved?.tagIds, isEmpty);
    });

    testWidgets('shows every tag to pick from', (tester) async {
      await useForm(
        tester,
        tags: [work, home],
        interact: () async {
          expect(chip('Work'), findsOneWidget);
          expect(chip('Home'), findsOneWidget);
          expect(find.text('New tag'), findsOneWidget);
        },
      );
    });

    testWidgets('can give a task several tags', (tester) async {
      final saved = await useForm(
        tester,
        tags: [work, home],
        interact: () async {
          await addTitle(tester, 'Plan move');
          await tester.tap(chip('Home'));
          await tester.pump();
          await tester.tap(chip('Work'));
          await tester.pump();
          await tester.tap(find.text('Add Task'));
        },
      );

      // Saved in the order the tags were created.
      expect(saved?.tagIds, ['work', 'home']);
    });

    testWidgets('tapping a chosen tag again removes it', (tester) async {
      final saved = await useForm(
        tester,
        tags: [work, home],
        interact: () async {
          await addTitle(tester, 'Plan move');
          await tester.tap(chip('Work'));
          await tester.pump();
          await tester.tap(chip('Work'));
          await tester.pump();
          await tester.tap(find.text('Add Task'));
        },
      );

      expect(saved?.tagIds, isEmpty);
    });

    testWidgets('editing starts with the task\'s current tags', (tester) async {
      final saved = await useForm(
        tester,
        task: existing(tags: ['work']),
        tags: [work, home],
        interact: () async {
          // Add Home on top of the existing Work tag.
          await tester.tap(chip('Home'));
          await tester.pump();
          await tester.tap(find.text('Save Changes'));
        },
      );

      expect(saved?.id, 'keep-me');
      expect(saved?.tagIds, ['work', 'home']);
    });

    testWidgets('editing can remove every tag', (tester) async {
      final saved = await useForm(
        tester,
        task: existing(tags: ['work', 'home']),
        tags: [work, home],
        interact: () async {
          await tester.tap(chip('Work'));
          await tester.pump();
          await tester.tap(chip('Home'));
          await tester.pump();
          await tester.tap(find.text('Save Changes'));
        },
      );

      expect(saved?.tagIds, isEmpty);
    });

    testWidgets('drops a tag that no longer exists when saving', (
      tester,
    ) async {
      final saved = await useForm(
        tester,
        task: existing(tags: ['work', 'deleted']),
        tags: [work, home],
        interact: () async {
          await tester.tap(find.text('Save Changes'));
        },
      );

      expect(saved?.tagIds, ['work']);
    });
  });

  group('creating a tag from the task form', () {
    testWidgets('New tag opens an editor, and the tag is chosen once saved', (
      tester,
    ) async {
      final saved = await useForm(
        tester,
        tags: [work],
        interact: () async {
          await addTitle(tester, 'Book dentist');
          await tester.tap(find.text('New tag'));
          await tester.pumpAndSettle();

          await tester.enterText(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextField),
            ),
            '  Health  ',
          );
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();

          expect(created.single.name, 'Health');
          expect(chip('Health'), findsOneWidget);

          await tester.tap(find.text('Add Task'));
        },
      );

      expect(saved?.tagIds, ['new-1']);
    });

    testWidgets('refuses a name that already exists', (tester) async {
      await useForm(
        tester,
        tags: [work],
        interact: () async {
          await tester.tap(find.text('New tag'));
          await tester.pumpAndSettle();

          await tester.enterText(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextField),
            ),
            'work',
          );
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();

          expect(
            find.text('You already have a tag called "work".'),
            findsOneWidget,
          );
          expect(created, isEmpty);

          await tester.tap(find.text('Cancel'));
        },
      );
    });

    testWidgets('cancelling the editor creates nothing', (tester) async {
      await useForm(
        tester,
        tags: [work],
        interact: () async {
          await tester.tap(find.text('New tag'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();

          expect(created, isEmpty);
        },
      );
    });

    testWidgets('the editor lets you pick a color', (tester) async {
      await useForm(
        tester,
        interact: () async {
          await tester.tap(find.text('New tag'));
          await tester.pumpAndSettle();

          await tester.enterText(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextField),
            ),
            'Errands',
          );
          await tester.tap(find.byKey(const ValueKey('tag-color-3')));
          await tester.pump();
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();

          expect(created.single.color, TagPalette.colors[3]);
        },
      );
    });

    testWidgets('suggests tags when there are none, and one tap adds it', (
      tester,
    ) async {
      final saved = await useForm(
        tester,
        interact: () async {
          expect(find.text('Suggestions'), findsOneWidget);

          await addTitle(tester, 'Finish essay');
          await tester.tap(find.widgetWithText(ActionChip, 'School'));
          await tester.pumpAndSettle();

          expect(created.single.name, 'School');
          // The new tag is selected, and no longer offered as a suggestion.
          expect(chip('School'), findsOneWidget);

          await tester.tap(find.text('Add Task'));
        },
      );

      expect(saved?.tagIds, ['new-1']);
    });

    testWidgets('has no New tag button when tags cannot be created', (
      tester,
    ) async {
      await useForm(
        tester,
        tags: [work],
        canCreate: false,
        interact: () async {
          expect(find.text('New tag'), findsNothing);
          expect(chip('Work'), findsOneWidget);
        },
      );
    });
  });
}
