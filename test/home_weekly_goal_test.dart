import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/habits/data/datasources/habit_progress_local_data_source.dart';
import 'package:little_by_little/features/habits/domain/habit_outcome_calculator.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/habits/domain/models/habit_progress.dart';
import 'package:little_by_little/features/home/presentation/screens/home_screen.dart';
import 'package:little_by_little/features/home/presentation/widgets/completed_habits_header.dart';
import 'package:material_ui/material_ui.dart';

class _FakeProgressSource extends HabitProgressLocalDataSource {
  final List<HabitProgress> stored;

  _FakeProgressSource(this.stored);

  @override
  Future<List<HabitProgress>> getProgressForHabits(
    List<String> habitIds,
  ) async => stored;
}

void main() {
  // 10 glasses a week. December 20, 2026 is a Sunday.
  final water = Habit(
    id: 'water',
    name: 'Water',
    emoji: '',
    color: const Color(0xFF80CFA0),
    trackingType: TrackingType.counter,
    counterGoal: 10,
    counterGoalPeriod: CounterGoalPeriod.weekly,
    scheduleType: HabitScheduleType.everyDay,
    createdAt: DateTime(2026, 12, 1),
  );

  HabitProgress log(int day, int count) => HabitProgress(
    habitId: 'water',
    date: DateTime(2026, 12, day),
    count: count,
  );

  bool doneOn(int day, List<HabitProgress> logs) =>
      HabitOutcomeCalculator.isDoneOn(water, DateTime(2026, 12, day), logs);

  Future<void> pumpHome(
    WidgetTester tester, {
    required DateTime now,
    required List<HabitProgress> logs,
  }) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: HomeScreen(
            habits: [water],
            progressDataSource: _FakeProgressSource(logs),
            clock: () => now,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('weekly goal rule', () {
    test('partial progress is not done', () {
      expect(doneOn(21, [log(21, 1)]), false);
    });

    test('done from the day the total is reached to the end of the week', () {
      final logs = [log(21, 4), log(23, 6)];

      expect(doneOn(22, logs), false);
      expect(doneOn(23, logs), true);
      expect(doneOn(26, logs), true);
    });

    test('a new week starts again', () {
      expect(doneOn(27, [log(21, 10)]), false);
    });
  });

  group('ring and list', () {
    testWidgets('partial progress counts in neither', (tester) async {
      await pumpHome(tester, now: DateTime(2026, 12, 23), logs: [log(23, 1)]);

      expect(find.text('0 / 1  habits completed'), findsOneWidget);
      expect(find.byType(CompletedHabitsHeader), findsNothing);
    });

    testWidgets('a goal reached earlier counts in both', (tester) async {
      await pumpHome(tester, now: DateTime(2026, 12, 23), logs: [log(21, 10)]);

      expect(find.text('1 / 1  habits completed'), findsOneWidget);
      expect(find.byType(CompletedHabitsHeader), findsOneWidget);
    });
  });
}
