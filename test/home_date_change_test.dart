import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/habits/data/datasources/habit_progress_local_data_source.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/habits/domain/models/habit_progress.dart';
import 'package:little_by_little/features/home/presentation/screens/home_screen.dart';
import 'package:little_by_little/features/home/presentation/widgets/completed_habits_header.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps progress in memory and records what gets saved.
class _FakeProgressSource extends HabitProgressLocalDataSource {
  final List<HabitProgress> stored = [];
  final List<HabitProgress> saved = [];

  @override
  Future<void> saveProgress(HabitProgress progress) async {
    saved.add(progress);
  }

  @override
  Future<List<HabitProgress>> getProgressForHabits(
    List<String> habitIds,
  ) async => stored;
}

void main() {
  late DateTime now;
  late _FakeProgressSource source;

  final walk = Habit(
    id: 'walk',
    name: 'Walking',
    emoji: '',
    color: const Color(0xFF80CFA0),
    trackingType: TrackingType.completion,
    scheduleType: HabitScheduleType.everyDay,
    createdAt: DateTime(2026, 12, 1),
  );

  setUp(() {
    now = DateTime(2026, 12, 25, 23, 59);
    source = _FakeProgressSource();
    source.stored.add(
      HabitProgress(
        habitId: 'walk',
        date: DateTime(2026, 12, 25),
        isCompleted: true,
      ),
    );
  });

  Future<void> pumpHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: HomeScreen(
            habits: [walk],
            progressDataSource: source,
            clock: () => now,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> resume(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  testWidgets('returning on a new day clears yesterday\'s progress', (
    tester,
  ) async {
    await pumpHome(tester);
    expect(find.byType(CompletedHabitsHeader), findsOneWidget);

    now = DateTime(2026, 12, 26, 8);
    await resume(tester);

    expect(find.byType(CompletedHabitsHeader), findsNothing);
    expect(find.text('Good morning.'), findsOneWidget);
  });

  testWidgets('an app left open refreshes after midnight', (tester) async {
    await pumpHome(tester);

    now = DateTime(2026, 12, 26, 0, 1);
    await tester.pump(const Duration(minutes: 2));
    await tester.pumpAndSettle();

    expect(find.byType(CompletedHabitsHeader), findsNothing);
  });

  testWidgets('returning on the same day keeps the progress', (tester) async {
    await pumpHome(tester);

    now = DateTime(2026, 12, 25, 23, 59, 30);
    await resume(tester);

    expect(find.byType(CompletedHabitsHeader), findsOneWidget);
  });

  testWidgets('a tap on a stale row reloads instead of saving', (tester) async {
    source.stored.clear();
    await pumpHome(tester);

    now = DateTime(2026, 12, 26, 0, 0);
    await tester.tap(find.byKey(const ValueKey('toggle-walk')));
    await tester.pumpAndSettle();
    expect(source.saved, isEmpty);

    // Once reloaded, the next tap saves to the new day.
    await tester.tap(find.byKey(const ValueKey('toggle-walk')));
    await tester.pumpAndSettle();
    expect(source.saved.single.date, now);
  });
}
