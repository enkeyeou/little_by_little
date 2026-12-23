import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/daily_tasks/data/datasources/tag_local_data_source.dart';
import 'package:little_by_little/features/daily_tasks/domain/models/tag.dart';
import 'package:little_by_little/features/daily_tasks/presentation/screens/manage_tags_screen.dart';
import 'package:little_by_little/features/settings/presentation/screens/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps tags in memory, so these tests never touch the real database.
class _FakeTags extends TagLocalDataSource {
  final List<Tag> tags;
  final Map<String, int> counts;
  final List<String> deleted = [];

  _FakeTags({List<Tag>? tags, Map<String, int>? counts})
    : tags = tags ?? [],
      counts = counts ?? {};

  @override
  Future<List<Tag>> getAllTags() async => List.of(tags);

  @override
  Future<void> insertTag(Tag tag) async => tags.add(tag);

  @override
  Future<void> updateTag(Tag tag) async {
    final index = tags.indexWhere((t) => t.id == tag.id);
    tags[index] = tag;
  }

  @override
  Future<void> deleteTag(String id) async {
    tags.removeWhere((t) => t.id == id);
    deleted.add(id);
  }

  @override
  Future<Map<String, int>> getTaskCounts() async => Map.of(counts);
}

Tag _tag(String id, String name, {int day = 1}) => Tag(
  id: id,
  name: name,
  color: const Color(0xFF80B8CF),
  createdAt: DateTime(2026, 12, day),
);

Widget _host(Widget screen) =>
    MaterialApp(theme: AppTheme.darkTheme, home: screen);

void main() {
  Future<void> pumpManage(WidgetTester tester, _FakeTags source) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host(ManageTagsScreen(dataSource: source)));
    await tester.pumpAndSettle();
  }

  Finder dialogField() => find.descendant(
    of: find.byType(AlertDialog),
    matching: find.byType(TextField),
  );

  group('Manage tags', () {
    testWidgets('lists tags with how many tasks use them', (tester) async {
      final source = _FakeTags(
        tags: [
          _tag('work', 'Work'),
          _tag('home', 'Home', day: 2),
          _tag('x', 'Solo', day: 3),
        ],
        counts: {'work': 2, 'home': 1},
      );
      await pumpManage(tester, source);

      expect(find.text('Work'), findsOneWidget);
      expect(find.text('2 tasks'), findsOneWidget);
      expect(find.text('1 task'), findsOneWidget);
      expect(find.text('Not used yet'), findsOneWidget);
    });

    testWidgets('shows suggestions, and one tap adds a tag', (tester) async {
      final source = _FakeTags();
      await pumpManage(tester, source);

      expect(find.text('No tags yet'), findsOneWidget);
      expect(find.text('Suggestions'), findsOneWidget);

      await tester.tap(find.widgetWithText(ActionChip, 'Work'));
      await tester.pumpAndSettle();

      expect(source.tags.single.name, 'Work');
      expect(find.text('No tags yet'), findsNothing);
      // Work is no longer suggested; the others still are.
      expect(find.widgetWithText(ActionChip, 'Work'), findsNothing);
      expect(find.widgetWithText(ActionChip, 'School'), findsOneWidget);
    });

    testWidgets('creates a tag with a name and color', (tester) async {
      final source = _FakeTags();
      await pumpManage(tester, source);

      await tester.tap(find.text('New tag'));
      await tester.pumpAndSettle();
      await tester.enterText(dialogField(), 'Side projects');
      await tester.tap(find.byKey(const ValueKey('tag-color-2')));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(source.tags.single.name, 'Side projects');
      expect(source.tags.single.color, TagPalette.colors[2]);
      expect(find.text('Side projects'), findsOneWidget);
    });

    testWidgets('will not create an empty or duplicate tag', (tester) async {
      final source = _FakeTags(tags: [_tag('work', 'Work')]);
      await pumpManage(tester, source);

      await tester.tap(find.text('New tag'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Give the tag a name.'), findsOneWidget);

      await tester.enterText(dialogField(), 'WORK');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        find.text('You already have a tag called "WORK".'),
        findsOneWidget,
      );
      expect(source.tags.length, 1);
    });

    testWidgets('renames and recolors a tag', (tester) async {
      final source = _FakeTags(tags: [_tag('work', 'Work')]);
      await pumpManage(tester, source);

      await tester.tap(find.byTooltip('Edit tag'));
      await tester.pumpAndSettle();
      expect(find.text('Edit tag'), findsOneWidget);

      await tester.enterText(dialogField(), 'Office');
      await tester.tap(find.byKey(const ValueKey('tag-color-4')));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(source.tags.single.id, 'work');
      expect(source.tags.single.name, 'Office');
      expect(source.tags.single.color, TagPalette.colors[4]);
    });

    testWidgets('a tag can keep its own name when edited', (tester) async {
      final source = _FakeTags(tags: [_tag('work', 'Work')]);
      await pumpManage(tester, source);

      await tester.tap(find.byTooltip('Edit tag'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('tag-color-1')));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(source.tags.single.name, 'Work');
      expect(source.tags.single.color, TagPalette.colors[1]);
    });

    testWidgets('deleting asks first and explains tasks are kept', (
      tester,
    ) async {
      final source = _FakeTags(
        tags: [_tag('work', 'Work')],
        counts: {'work': 3},
      );
      await pumpManage(tester, source);

      await tester.tap(find.byTooltip('Delete tag'));
      await tester.pumpAndSettle();

      expect(find.text('Delete tag?'), findsOneWidget);
      expect(
        find.text(
          '"Work" will be removed from 3 tasks. The tasks themselves are kept.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(source.deleted, isEmpty);
      expect(find.text('Work'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete tag'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(source.deleted, ['work']);
      expect(find.byTooltip('Delete tag'), findsNothing);
      expect(find.text('No tags yet'), findsOneWidget);
      // The name is free again, so it is offered as a suggestion.
      expect(find.widgetWithText(ActionChip, 'Work'), findsOneWidget);
    });

    testWidgets('deleting an unused tag does not mention tasks', (
      tester,
    ) async {
      final source = _FakeTags(tags: [_tag('work', 'Work')]);
      await pumpManage(tester, source);

      await tester.tap(find.byTooltip('Delete tag'));
      await tester.pumpAndSettle();

      expect(find.text('"Work" will be deleted.'), findsOneWidget);
    });

    testWidgets('fits a narrow screen without overflow', (tester) async {
      final source = _FakeTags(
        tags: [
          _tag('long', 'A fairly long tag name'),
          _tag('w', 'Work', day: 2),
        ],
        counts: {'long': 12},
      );
      tester.view.physicalSize = const Size(320, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_host(ManageTagsScreen(dataSource: source)));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('Settings', () {
    testWidgets('has a Tags card that opens tag management', (tester) async {
      var opened = 0;
      await tester.pumpWidget(
        _host(Scaffold(body: SettingsScreen(onManageTags: () => opened++))),
      );

      expect(find.text('Tags'), findsOneWidget);

      await tester.tap(find.text('Manage tags'));
      expect(opened, 1);
    });

    testWidgets('hides the Tags card when tag management is unavailable', (
      tester,
    ) async {
      await tester.pumpWidget(_host(const Scaffold(body: SettingsScreen())));

      expect(find.text('Manage tags'), findsNothing);
      expect(find.text('Copy backup'), findsOneWidget);
    });
  });
}
