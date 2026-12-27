import 'package:material_ui/material_ui.dart';

import '../features/reminders/local_reminders.dart';
import 'theme/app_theme.dart';
import 'app_shell.dart';

class LittleByLittleApp extends StatelessWidget {
  const LittleByLittleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Little by Little',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: AppShell(reminders: LocalReminders()),
    );
  }
}
