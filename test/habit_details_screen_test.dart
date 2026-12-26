import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/habits/data/datasources/habit_progress_local_data_source.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/habits/domain/models/habit_progress.dart';
import 'package:little_by_little/features/habits/presentation/screens/habit_details_screen.dart';
import 'package:material_ui/material_ui.dart';

class _FakeProgressSource extends HabitProgressLocalDataSource {
  final List<HabitProgress> saved = [];

  @override
  Future<List<HabitProgress>> getProgressForHabit(String habitId) async =>
      saved;

  @override
  Future<HabitProgress?> getProgress(String habitId, DateTime date) async =>
      null;

  @override
  Future<void> saveProgress(HabitProgress progress) async {
    saved.add(progress);
  }
}

void main() {
  testWidgets('shows the habit and saves an edited day', (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final source = _FakeProgressSource();
    final today = DateTime.now();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: HabitDetailsScreen(
          habit: Habit(
            id: 'a',
            name: 'Read',
            emoji: '',
            color: const Color(0xFF80CFA0),
            trackingType: TrackingType.completion,
            scheduleType: HabitScheduleType.everyDay,
            createdAt: DateTime(today.year, today.month, today.day),
          ),
          initialDate: today,
          progressDataSource: source,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit Progress'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(source.saved.single.isCompleted, true);
    expect(find.text('Total completions'), findsOneWidget);
    expect(find.text('Habit information'), findsOneWidget);
  });
}
