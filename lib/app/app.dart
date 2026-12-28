import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../features/reminders/local_reminders.dart';
import 'app_shell.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

class LittleByLittleApp extends StatefulWidget {
  const LittleByLittleApp({super.key});

  @override
  State<LittleByLittleApp> createState() => _LittleByLittleAppState();
}

class _LittleByLittleAppState extends State<LittleByLittleApp> {
  final _theme = ThemeController();
  final _reminders = LocalReminders();

  @override
  void initState() {
    super.initState();
    _theme.load();
  }

  @override
  void dispose() {
    _theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _theme,
      builder: (context, mode, _) => MaterialApp(
        title: 'Little by Little',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: mode,
        // Keeps the status bar icons readable on screens without an app bar.
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: Theme.of(context).brightness == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: child!,
        ),
        home: AppShell(reminders: _reminders, theme: _theme),
      ),
    );
  }
}
