import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/habits/data/datasources/habit_progress_local_data_source.dart';
import 'package:little_by_little/features/habits/domain/habit_outcome_calculator.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/habits/domain/models/habit_progress.dart';
import 'package:little_by_little/features/history/presentation/screens/history_screen.dart';
import 'package:little_by_little/features/history/presentation/widgets/history_day_card.dart';
import 'package:material_ui/material_ui.dart';

/// Returns canned progress, so these tests never touch the real database.
class _FakeProgressSource extends HabitProgressLocalDataSource {
  final List<HabitProgress> items;

  _FakeProgressSource(this.items);

  @override
  Future<List<HabitProgress>> getProgressForHabits(
    List<String> habitIds,
  ) async => items;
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
  // Created today, so History has exactly one day card to look at.
  final created = today;
  // Created three days ago, so History has a card for each of the four days.
  final createdEarlier = DateTime(today.year, today.month, today.day - 3);

  final water = Habit(
    id: 'water',
    name: 'Drink water',
    emoji: '',
    color: const Color(0xFF5AB0E0),
    trackingType: TrackingType.counter,
    counterGoal: 8,
    counterUnit: 'glasses',
    scheduleType: HabitScheduleType.everyDay,
    createdAt: created,
  );

  final walk = Habit(
    id: 'walk',
    name: 'Walking',
    emoji: '',
    color: const Color(0xFF80CFA0),
    trackingType: TrackingType.completion,
    scheduleType: HabitScheduleType.everyDay,
    createdAt: created,
  );

  final progress = [
    HabitProgress(habitId: 'water', date: today, count: 5),
    HabitProgress(habitId: 'walk', date: today, isCompleted: true),
  ];

  /// Finds [text] only inside day cards, not in the filter chips.
  Finder inCards(String text) => find.descendant(
    of: find.byType(HistoryDayCard),
    matching: find.text(text),
  );

  Future<void> pumpHistory(WidgetTester tester) async {
    await tester.pumpWidget(
      _host(
        HistoryScreen(
          habits: [water, walk],
          progressDataSource: _FakeProgressSource(progress),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('HistoryScreen', () {
    testWidgets('shows counter amounts with their goal and unit', (
      WidgetTester tester,
    ) async {
      await pumpHistory(tester);

      expect(find.text('Today'), findsOneWidget);
      expect(find.text('5 / 8 glasses'), findsOneWidget);
      expect(inCards('Drink water'), findsOneWidget);
      expect(inCards('Walking'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows a card for each day since the habits were created', (
      WidgetTester tester,
    ) async {
      final oldWater = Habit(
        id: 'water',
        name: 'Drink water',
        emoji: '',
        color: const Color(0xFF5AB0E0),
        trackingType: TrackingType.counter,
        counterGoal: 8,
        counterUnit: 'glasses',
        scheduleType: HabitScheduleType.everyDay,
        createdAt: createdEarlier,
      );
      final oldWalk = Habit(
        id: 'walk',
        name: 'Walking',
        emoji: '',
        color: const Color(0xFF80CFA0),
        trackingType: TrackingType.completion,
        scheduleType: HabitScheduleType.everyDay,
        createdAt: createdEarlier,
      );

      await tester.pumpWidget(
        _host(
          HistoryScreen(
            habits: [oldWater, oldWalk],
            progressDataSource: _FakeProgressSource(progress),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Today plus the three days before it.
      expect(find.byType(HistoryDayCard), findsNWidgets(4));
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      // Both habits were missed on each of the three earlier days.
      expect(find.text('Not done'), findsNWidgets(6));
    });

    testWidgets('offers date navigation and a filter for every habit', (
      WidgetTester tester,
    ) async {
      await pumpHistory(tester);

      expect(find.text('Jump to date'), findsOneWidget);
      expect(find.text('All habits'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Drink water'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Walking'), findsOneWidget);
    });

    testWidgets('filtering by a habit hides the others', (
      WidgetTester tester,
    ) async {
      await pumpHistory(tester);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Walking'));
      await tester.pumpAndSettle();

      expect(inCards('Walking'), findsOneWidget);
      expect(inCards('Drink water'), findsNothing);

      await tester.tap(find.widgetWithText(ChoiceChip, 'All habits'));
      await tester.pumpAndSettle();

      expect(inCards('Drink water'), findsOneWidget);
    });
  });

  group('HistoryDayCard', () {
    testWidgets('reports which habit was tapped', (WidgetTester tester) async {
      String? tappedId;

      await tester.pumpWidget(
        _host(
          HistoryDayCard(
            day: today,
            today: today,
            entries: [
              HabitDayEntry(habit: water, isDue: true, isDone: false, count: 3),
            ],
            onEntryTap: (entry) => tappedId = entry.habit.id,
          ),
        ),
      );

      await tester.tap(find.text('Drink water'));
      await tester.pump();

      expect(tappedId, 'water');
      expect(find.text('3 / 8 glasses'), findsOneWidget);
    });

    testWidgets('shows no tap affordance when there is no handler', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _host(
          HistoryDayCard(
            day: today,
            today: today,
            entries: [HabitDayEntry(habit: walk, isDue: true, isDone: true)],
          ),
        ),
      );

      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
    });
  });
}
