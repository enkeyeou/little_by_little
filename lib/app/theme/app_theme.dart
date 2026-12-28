import 'package:material_ui/material_ui.dart';

import 'app_palette.dart';
import 'app_tokens.dart';

class AppTheme {
  AppTheme._();

  static OutlinedBorder _shape(double radius) =>
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.medium),
        borderSide: BorderSide(color: color, width: width),
      );

  static ThemeData get darkTheme => _build(AppPalette.dark, Brightness.dark);

  static ThemeData get lightTheme => _build(AppPalette.light, Brightness.light);

  static ThemeData _build(AppPalette colors, Brightness brightness) {
    final scheme = brightness == Brightness.dark
        ? const ColorScheme.dark()
        : const ColorScheme.light();

    return ThemeData(
      extensions: [colors],
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: colors.background,

      colorScheme: scheme.copyWith(
        primary: colors.primary,
        onPrimary: colors.background,
        secondary: colors.primaryMuted,
        surface: colors.surface,
        onSurface: colors.textPrimary,
        error: colors.danger,
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        centerTitle: false,
      ),

      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colors.surface,
        border: _inputBorder(colors.border),
        enabledBorder: _inputBorder(colors.border),
        focusedBorder: _inputBorder(colors.primary, width: 2),
        errorBorder: _inputBorder(colors.danger),
        focusedErrorBorder: _inputBorder(colors.danger, width: 2),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: _shape(AppRadius.medium),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.primary,
          side: BorderSide(color: colors.border),
          minimumSize: const Size(64, 48),
          shape: _shape(AppRadius.medium),
        ),
      ),

      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          foregroundColor: colors.textSecondary,
          selectedForegroundColor: colors.primary,
          selectedBackgroundColor: colors.primary.withValues(alpha: 0.15),
          side: BorderSide(color: colors.border),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        shape: _shape(AppRadius.large),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.large),
          ),
        ),
      ),

      datePickerTheme: DatePickerThemeData(
        backgroundColor: colors.surface,
        shape: _shape(AppRadius.large),
      ),

      timePickerTheme: TimePickerThemeData(
        backgroundColor: colors.surface,
        shape: _shape(AppRadius.large),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.surfaceElevated,
        contentTextStyle: TextStyle(color: colors.textPrimary),
        actionTextColor: colors.primary,
        shape: _shape(AppRadius.medium),
      ),

      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colors.border),
        ),
      ),

      textTheme: TextTheme(
        headlineLarge: TextStyle(
          color: colors.textPrimary,
          fontWeight: FontWeight.bold,
        ),
        headlineMedium: TextStyle(
          color: colors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: TextStyle(
          color: colors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(color: colors.textPrimary),
        bodyMedium: TextStyle(color: colors.textSecondary),
        bodySmall: TextStyle(color: colors.textMuted),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primary,
        foregroundColor: colors.background,
      ),

      dividerTheme: DividerThemeData(color: colors.border),
    );
  }
}
