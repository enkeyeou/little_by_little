import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/core/utils/calendar_dates.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/habits/presentation/screens/add_habit_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Habit? saved;

  setUp(() => saved = null);

  // Opens the form on a phone-sized screen and records what it returns.
  Future<void> openForm(WidgetTester tester, {Habit? habit}) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              saved = await Navigator.push<Habit>(
                context,
                MaterialPageRoute(builder: (_) => AddHabitScreen(habit: habit)),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.pumpAndSettle(); 
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Habit counterHabit() => Habit(
    id: '1',
    name: 'Drink water',
    emoji: '💧',
    iconKey: 'water',
    color: const Color(0xFF80B8CF),
    trackingType: TrackingType.counter,
    counterGoal: 8,
    counterUnit: 'glasses',
    scheduleType: HabitScheduleType.everyDay,
    createdAt: DateTime(2026, 1, 1),
  );

  testWidgets('creates a habit from the chosen options', (tester) async {
    await openForm(tester);

    await tester.enterText(find.byType(TextField).first, '  Read  ');
    await tapVisible(tester, find.byKey(const ValueKey('habit-icon-book')));
    await tapVisible(tester, find.text('Weekly target'));
    await tapVisible(tester, find.text('Create habit'));

    expect(saved?.name, 'Read');
    expect(saved?.iconKey, 'book');
    expect(saved?.scheduleType, HabitScheduleType.weeklyTarget);
    expect(saved?.trackingType, TrackingType.completion);
  });

  testWidgets('scrolls back to a missing name', (tester) async {
    await openForm(tester);

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -2000),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create habit'));
    await tester.pumpAndSettle();

    final error = find.text('Please enter a habit name.');
    expect(error, findsOneWidget);
    expect(tester.getTopLeft(error).dy, inInclusiveRange(0, 780));
    expect(saved, isNull);
  });

  testWidgets('editing keeps the saved color, target and unit', (tester) async {
    await openForm(tester, habit: counterHabit());

    expect(find.widgetWithText(TextField, '8'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'glasses'), findsOneWidget);

    await tapVisible(tester, find.text('Save changes'));

    expect(saved?.color, const Color(0xFF80B8CF));
    expect(saved?.counterGoal, 8);
    expect(saved?.counterUnit, 'glasses');
  });

  testWidgets('asks for a day before saving selected days', (tester) async {
    await openForm(tester);

    await tester.enterText(find.byType(TextField).first, 'Run');
    await tapVisible(tester, find.text('Selected days'));
    await tapVisible(tester, find.text('Create habit'));

    expect(find.text('Please select at least one day.'), findsOneWidget);
    expect(saved, isNull);

    await tapVisible(tester, find.text(CalendarDates.weekdayAbbreviations[1]));
    await tapVisible(tester, find.text('Create habit'));

    expect(saved?.selectedWeekdays, {DateTime.monday});
  });

  testWidgets('changes the repeat interval with the stepper', (tester) async {
    await openForm(tester);

    await tester.enterText(find.byType(TextField).first, 'Stretch');
    await tapVisible(tester, find.text('Every N days'));
    await tapVisible(tester, find.byTooltip('Increase'));
    await tapVisible(tester, find.text('Create habit'));

    expect(saved?.scheduleType, HabitScheduleType.everyNDays);
    expect(saved?.everyNDays, 3);
  });
}
