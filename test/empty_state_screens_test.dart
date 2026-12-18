import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:little_by_little/features/history/presentation/screens/history_screen.dart';
import 'package:little_by_little/features/insights/presentation/screens/insights_screen.dart';
import 'package:little_by_little/features/settings/presentation/screens/settings_screen.dart';

/// Pumps a single screen on its own. These tests deliberately avoid AppShell:
/// it starts real database queries on launch, and a test that ends while they
/// are still running fails with "A Timer is still pending".
Widget _host(Widget screen) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    home: Scaffold(body: screen),
  );
}

void main() {
  testWidgets('Insights shows an empty state when there are no habits', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_host(const InsightsScreen(habits: <Habit>[])));

    expect(find.text('Insights'), findsOneWidget);
    expect(find.text('Nothing to show yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('History shows an empty state when there are no habits', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_host(const HistoryScreen(habits: <Habit>[])));

    expect(find.text('History'), findsOneWidget);
    expect(find.text('No history yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Settings shows the backup actions', (WidgetTester tester) async {
    await tester.pumpWidget(_host(const SettingsScreen()));

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Copy backup'), findsOneWidget);
    expect(find.text('Restore from clipboard'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
