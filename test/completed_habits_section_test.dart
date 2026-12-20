import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/habits/data/datasources/habit_progress_local_data_source.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/habits/domain/models/habit_progress.dart';
import 'package:little_by_little/features/home/presentation/screens/home_screen.dart';
import 'package:little_by_little/features/home/presentation/widgets/completed_habits_header.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps progress in memory, so these tests never touch the real database.
class _FakeProgressSource extends HabitProgressLocalDataSource {
  final Map<String, HabitProgress> _store = {};

  String _key(String habitId, DateTime date) =>
      '$habitId|${date.year}-${date.month}-${date.day}';

  void seed(HabitProgress progress) {
    _store[_key(progress.habitId, progress.date)] = progress;
  }

  @override
  Future<void> saveProgress(HabitProgress progress) async {
    seed(progress);
  }

  @override
  Future<List<HabitProgress>> getProgressForHabits(
    List<String> habitIds,
  ) async {
    return _store.values.where((p) => habitIds.contains(p.habitId)).toList();
  }
}

Widget _host(Widget screen) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    home: Scaffold(body: screen),
  );
}

void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  Habit completion(String id, String name) {
    return Habit(
      id: id,
      name: name,
      emoji: '',
      color: const Color(0xFF80CFA0),
      trackingType: TrackingType.completion,
      scheduleType: HabitScheduleType.everyDay,
      createdAt: today,
    );
  }

  final walk = completion('walk', 'Walking');
  final read = completion('read', 'Reading');
  final water = Habit(
    id: 'water',
    name: 'Drink water',
    emoji: '',
    color: const Color(0xFF5AB0E0),
    trackingType: TrackingType.counter,
    counterGoal: 2,
    counterUnit: 'glasses',
    scheduleType: HabitScheduleType.everyDay,
    createdAt: today,
  );

  late _FakeProgressSource source;

  setUp(() {
    source = _FakeProgressSource();
  });

  /// A tall window, so every row is on screen and can be tapped.
  Future<void> pumpHome(
    WidgetTester tester,
    List<Habit> habits, {
    Size size = const Size(800, 2000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(HomeScreen(habits: habits, progressDataSource: source)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tick(WidgetTester tester, String habitId) async {
    await tester.tap(find.byKey(ValueKey('toggle-$habitId')));
    await tester.pumpAndSettle();
  }

  /// 1 when the habit's row is shown, 0 when it has faded out.
  double visibility(WidgetTester tester, String habitId) {
    return tester
        .widget<AnimatedOpacity>(
          find.byKey(ValueKey('habit-visibility-$habitId')),
        )
        .opacity;
  }

  Finder countBadge(String count) => find.descendant(
    of: find.byType(CompletedHabitsHeader),
    matching: find.text(count),
  );

  group('Completed section on Home', () {
    testWidgets('does not appear until a habit is completed', (tester) async {
      await pumpHome(tester, [walk, read]);

      expect(find.byType(CompletedHabitsHeader), findsNothing);
      expect(visibility(tester, 'walk'), 1);
      expect(visibility(tester, 'read'), 1);
    });

    testWidgets('a completed habit moves into the collapsed section', (
      tester,
    ) async {
      await pumpHome(tester, [walk, read]);

      await tick(tester, 'walk');

      expect(find.text('Completed'), findsOneWidget);
      expect(countBadge('1'), findsOneWidget);
      expect(visibility(tester, 'walk'), 0);
      expect(visibility(tester, 'read'), 1);
    });

    testWidgets('tapping the header expands and collapses it', (tester) async {
      await pumpHome(tester, [walk, read]);
      await tick(tester, 'walk');

      await tester.tap(find.text('Completed'));
      await tester.pumpAndSettle();
      expect(visibility(tester, 'walk'), 1);

      await tester.tap(find.text('Completed'));
      await tester.pumpAndSettle();
      expect(visibility(tester, 'walk'), 0);
    });

    testWidgets('unticking returns the habit to the main list', (tester) async {
      await pumpHome(tester, [walk, read]);
      await tick(tester, 'walk');

      await tester.tap(find.text('Completed'));
      await tester.pumpAndSettle();
      await tick(tester, 'walk');

      expect(find.byType(CompletedHabitsHeader), findsNothing);
      expect(visibility(tester, 'walk'), 1);
    });

    testWidgets('counter habits move once their goal is reached', (
      tester,
    ) async {
      await pumpHome(tester, [water, read]);

      await tester.tap(find.byTooltip('Increase'));
      await tester.pumpAndSettle();
      expect(find.byType(CompletedHabitsHeader), findsNothing);

      await tester.tap(find.byTooltip('Increase'));
      await tester.pumpAndSettle();

      expect(countBadge('1'), findsOneWidget);
      expect(visibility(tester, 'water'), 0);
      expect(visibility(tester, 'read'), 1);
    });

    testWidgets('the count updates and the section stays open', (tester) async {
      await pumpHome(tester, [walk, read]);
      await tick(tester, 'walk');

      await tester.tap(find.text('Completed'));
      await tester.pumpAndSettle();

      await tick(tester, 'read');

      expect(countBadge('2'), findsOneWidget);
      expect(visibility(tester, 'walk'), 1);
      expect(visibility(tester, 'read'), 1);
    });

    testWidgets('shows habits already completed earlier today', (tester) async {
      source.seed(
        HabitProgress(habitId: 'walk', date: today, isCompleted: true),
      );

      await pumpHome(tester, [walk, read]);

      expect(countBadge('1'), findsOneWidget);
      expect(visibility(tester, 'walk'), 0);
    });

    testWidgets('fits a narrow screen without overflow', (tester) async {
      source.seed(
        HabitProgress(habitId: 'walk', date: today, isCompleted: true),
      );
      await pumpHome(tester, [walk, read], size: const Size(320, 2000));

      await tester.tap(find.text('Completed'));
      await tester.pumpAndSettle();

      expect(visibility(tester, 'walk'), 1);
      expect(tester.takeException(), isNull);
    });
  });
}
