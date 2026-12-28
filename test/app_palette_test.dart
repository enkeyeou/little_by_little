import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/app/theme/app_palette.dart';
import 'package:little_by_little/features/home/presentation/widgets/streak_chip.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<Color?> iconColor(WidgetTester tester, ThemeData theme) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(body: StreakChip(days: 3)),
      ),
    );
    await tester.pumpAndSettle();
    return tester.widget<Icon>(find.byType(Icon)).color;
  }

  testWidgets('widgets take their colors from the theme', (tester) async {
    const red = Color(0xFFFF0000);
    final theme = ThemeData(
      extensions: [AppPalette.dark.copyWith(primary: red)],
    );

    expect(await iconColor(tester, theme), red);
  });

  testWidgets('falls back to dark without the app theme', (tester) async {
    expect(await iconColor(tester, ThemeData()), AppPalette.dark.primary);
  });
}
