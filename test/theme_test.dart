import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_palette.dart';
import 'package:little_by_little/app/theme/app_theme.dart';
import 'package:little_by_little/app/theme/theme_controller.dart';
import 'package:little_by_little/features/settings/presentation/screens/settings_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrast(Color a, Color b) {
  final first = a.computeLuminance() + 0.05;
  final second = b.computeLuminance() + 0.05;
  return first > second ? first / second : second / first;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('light text colors are readable on light surfaces', () {
    const colors = AppPalette.light;

    for (final surface in [colors.background, colors.surface]) {
      for (final text in [
        colors.textPrimary,
        colors.textSecondary,
        colors.textMuted,
        colors.primary,
        colors.warning,
        colors.danger,
      ]) {
        expect(_contrast(text, surface), greaterThanOrEqualTo(4.5));
      }
    }
  });

  test('the chosen theme is remembered', () async {
    final first = ThemeController();
    expect(first.value, ThemeMode.dark);

    await first.select(ThemeMode.light);
    final second = ThemeController();
    await second.load();

    expect(second.value, ThemeMode.light);
  });

  testWidgets('Settings changes the theme', (tester) async {
    final theme = ThemeController();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: SettingsScreen(theme: theme)),
      ),
    );
    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();

    expect(theme.value, ThemeMode.system);
  });
}
