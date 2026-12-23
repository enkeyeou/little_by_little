import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/daily_task.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/tag.dart';
import 'package:little_by_little/features/daily_tasks/presentation/screens/daily_tasks_screen.dart';
import 'package:little_by_little/features/daily_tasks/presentation/widgets/daily_task_card.dart';
import 'package:little_by_little/features/daily_tasks/presentation/widgets/tag_chip.dart';
import 'package:little_by_little/features/daily_tasks/presentation/widgets/tag_filter_bar.dart';
import 'package:little_by_little/features/daily_tasks/presentation/widgets/tags_scope.dart';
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

  DailyTask task(
    String id,
    String title, {
    List<String> tags = const [],
    DateTime? date,
    bool undated = false,
  }) {
    return DailyTask(
      id: id,
      title: title,
      date: undated ? null : (date ?? today),
      createdAt: DateTime(2026, 12, 1),
      tagIds: tags,
    );
  }

  final tasks = [
    task('a', 'Pay rent', tags: ['home']),
    task('b', 'Write report', tags: ['work']),
    task('c', 'Plan move', tags: ['work', 'home']),
    task('d', 'Untagged chore'),
  ];

  var manageTaps = 0;

  setUp(() => manageTaps = 0);

  DailyTasksScreen screen(List<DailyTask> allTasks, List<Tag> tags) {
    return DailyTasksScreen(
      tasks: allTasks,
      allTasks: allTasks,
      selectedDate: today,
      onDateChanged: (_) {},
      onTaskUpdated: (_) {},
      onTaskTapped: (_) {},
      onTaskDeleted: (_) {},
      tags: tags,
      onManageTags: () => manageTaps++,
    );
  }

  /// A tall window, so everything is on screen and can be tapped.
  Future<void> pumpScreen(
    WidgetTester tester, {
    List<DailyTask>? allTasks,
    List<Tag> tags = const [],
    Size size = const Size(800, 3000),
    bool listView = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host(screen(allTasks ?? tasks, tags)));
    await tester.pumpAndSettle();

    if (listView) {
      await tester.tap(find.text('List'));
      await tester.pumpAndSettle();
    }
  }

  Future<void> toggle(WidgetTester tester, String tagName) async {
    await tester.tap(find.widgetWithText(TagSelectChip, tagName));
    await tester.pumpAndSettle();
  }

  group('tag chips', () {
    testWidgets('are shown on a task for the tags it has', (tester) async {
      await tester.pumpWidget(
        _host(
          TagsScope(
            tagsById: {work.id: work, home.id: home},
            child: DailyTaskCard(
              task: task('x', 'Plan move', tags: ['work', 'home']),
              onTaskUpdated: (_) {},
              onTaskTapped: (_) {},
            ),
          ),
        ),
      );

      expect(find.byType(TagChip), findsNWidgets(2));
      expect(find.text('Work'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('are skipped for tags that no longer exist', (tester) async {
      await tester.pumpWidget(
        _host(
          TagsScope(
            tagsById: {work.id: work},
            child: DailyTaskCard(
              task: task('x', 'Plan move', tags: ['work', 'deleted']),
              onTaskUpdated: (_) {},
              onTaskTapped: (_) {},
            ),
          ),
        ),
      );

      expect(find.byType(TagChip), findsOneWidget);
    });

    testWidgets('a task without tags shows none', (tester) async {
      await tester.pumpWidget(
        _host(
          TagsScope(
            tagsById: {work.id: work},
            child: DailyTaskCard(
              task: task('x', 'Plain'),
              onTaskUpdated: (_) {},
              onTaskTapped: (_) {},
            ),
          ),
        ),
      );

      expect(find.byType(TagChip), findsNothing);
    });

    testWidgets('appear on the task cards in the list', (tester) async {
      await pumpScreen(tester, tags: [work, home]);

      final onCards = find.descendant(
        of: find.byType(DailyTaskCard),
        matching: find.byType(TagChip),
      );
      // 1 + 1 + 2 + 0 tags across the four tasks.
      expect(onCards, findsNWidgets(4));
    });
  });

  group('tag filter', () {
    testWidgets('is hidden until there are tags', (tester) async {
      await pumpScreen(tester);

      expect(find.byType(TagFilterBar), findsNothing);
      expect(find.text('Pay rent'), findsOneWidget);
    });

    testWidgets('starts with every task showing and All selected', (
      tester,
    ) async {
      await pumpScreen(tester, tags: [work, home]);

      expect(find.byType(TagFilterBar), findsOneWidget);
      for (final title in [
        'Pay rent',
        'Write report',
        'Plan move',
        'Untagged chore',
      ]) {
        expect(find.text(title), findsOneWidget);
      }
    });

    testWidgets('selecting one tag shows only tasks with it', (tester) async {
      await pumpScreen(tester, tags: [work, home]);

      await toggle(tester, 'Work');

      expect(find.text('Write report'), findsOneWidget);
      expect(find.text('Plan move'), findsOneWidget);
      expect(find.text('Pay rent'), findsNothing);
      expect(find.text('Untagged chore'), findsNothing);
    });

    testWidgets('selecting several tags shows tasks with any of them', (
      tester,
    ) async {
      await pumpScreen(tester, tags: [work, home]);

      await toggle(tester, 'Work');
      await toggle(tester, 'Home');

      expect(find.text('Pay rent'), findsOneWidget);
      expect(find.text('Write report'), findsOneWidget);
      expect(find.text('Plan move'), findsOneWidget);
      expect(find.text('Untagged chore'), findsNothing);
    });

    testWidgets('tapping a selected tag again removes it from the filter', (
      tester,
    ) async {
      await pumpScreen(tester, tags: [work, home]);

      await toggle(tester, 'Work');
      await toggle(tester, 'Work');

      expect(find.text('Untagged chore'), findsOneWidget);
    });

    testWidgets('All clears the filter', (tester) async {
      await pumpScreen(tester, tags: [work, home]);
      await toggle(tester, 'Work');
      expect(find.text('Pay rent'), findsNothing);

      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();

      expect(find.text('Pay rent'), findsOneWidget);
      expect(find.text('Untagged chore'), findsOneWidget);
    });

    testWidgets('also filters the calendar view\'s day list', (tester) async {
      await pumpScreen(tester, tags: [work, home], listView: false);

      await toggle(tester, 'Work');

      expect(find.text('Write report'), findsOneWidget);
      expect(find.text('Pay rent'), findsNothing);
    });

    testWidgets('also filters undated tasks', (tester) async {
      await pumpScreen(
        tester,
        tags: [work, home],
        allTasks: [
          task('u1', 'Someday work', tags: ['work'], undated: true),
          task('u2', 'Someday plain', undated: true),
        ],
      );

      await toggle(tester, 'Work');
      await tester.tap(find.text('Undated'));
      await tester.pumpAndSettle();

      expect(find.text('Someday work'), findsOneWidget);
      expect(find.text('Someday plain'), findsNothing);
    });

    testWidgets('forgets a filter tag once it has been deleted', (
      tester,
    ) async {
      await pumpScreen(tester, tags: [work, home]);
      await toggle(tester, 'Work');
      expect(find.text('Untagged chore'), findsNothing);

      // The Work tag is deleted elsewhere in the app.
      await tester.pumpWidget(_host(screen(tasks, [home])));
      await tester.pumpAndSettle();

      expect(find.text('Untagged chore'), findsOneWidget);
      expect(find.text('Pay rent'), findsOneWidget);
    });

    testWidgets('has a button that opens tag management', (tester) async {
      await pumpScreen(tester, tags: [work, home]);

      await tester.tap(find.byTooltip('Manage tags'));

      expect(manageTaps, 1);
    });

    testWidgets('fits a narrow screen without overflow', (tester) async {
      final longTag = Tag(
        id: 'long',
        name: 'A fairly long tag name',
        color: const Color(0xFF9B91D4),
        createdAt: DateTime(2026, 12, 3),
      );
      await pumpScreen(
        tester,
        tags: [work, home, longTag],
        allTasks: [
          task('a', 'Pay the quarterly rent', tags: ['home', 'long']),
          task('b', 'Write report', tags: ['work']),
        ],
        size: const Size(320, 3000),
      );

      expect(tester.takeException(), isNull);

      await toggle(tester, 'Work');
      expect(tester.takeException(), isNull);
    });
  });
}
