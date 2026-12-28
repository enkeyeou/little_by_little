import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
import '../../domain/models/habit.dart';
import '../widgets/inactive_habit_tile.dart';
import 'habit_details_screen.dart';

class ArchivedHabitsScreen extends StatefulWidget {
  /// All habits; only the archived ones are listed.
  final List<Habit> habits;
  final Future<void> Function(Habit habit) onHabitUpdated;
  final Future<bool> Function(String id) onHabitDeleted;

  const ArchivedHabitsScreen({
    super.key,
    required this.habits,
    required this.onHabitUpdated,
    required this.onHabitDeleted,
  });

  @override
  State<ArchivedHabitsScreen> createState() => _ArchivedHabitsScreenState();
}

class _ArchivedHabitsScreenState extends State<ArchivedHabitsScreen> {
  Future<void> _openDetails(Habit habit) async {
    final updated = await Navigator.push<Habit>(
      context,
      MaterialPageRoute(
        builder: (context) => HabitDetailsScreen(
          habit: habit,
          onHabitDeleted: widget.onHabitDeleted,
        ),
      ),
    );

    if (updated != null) await widget.onHabitUpdated(updated);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final archived = widget.habits.where((habit) => habit.isArchived).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Archived habits')),
      body: SafeArea(
        child: archived.isEmpty
            ? Center(
                child: Text(
                  'No archived habits.',
                  style: TextStyle(color: context.colors.textSecondary),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  for (final habit in archived)
                    InactiveHabitTile(
                      habit: habit,
                      onTap: () => _openDetails(habit),
                    ),
                ],
              ),
      ),
    );
  }
}
