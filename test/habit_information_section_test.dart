import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/habits/presentation/widgets/habit_information_section.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('lists selected days in week order', (tester) async {
    final habit = Habit(
      id: '1',
      name: 'Run',
      emoji: '',
      color: const Color(0xFF80CFA0),
      trackingType: TrackingType.completion,
      scheduleType: HabitScheduleType.selectedDays,
      // In the order they were tapped.
      selectedWeekdays: const {
        DateTime.friday,
        DateTime.monday,
        DateTime.sunday,
      },
      createdAt: DateTime(2026, 1, 1),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: HabitInformationSection(habit: habit)),
      ),
    );

    expect(find.text('Sunday, Monday, Friday'), findsOneWidget);
  });
}
