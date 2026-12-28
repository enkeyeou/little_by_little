import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../habits/domain/models/habit.dart';
import '../../../habits/presentation/widgets/inactive_habit_tile.dart';

/// Paused habits, collapsed at the bottom of Home so they can be resumed.
class PausedHabitsSection extends StatelessWidget {
  final List<Habit> habits;
  final ValueChanged<Habit> onHabitTapped;

  const PausedHabitsSection({
    super.key,
    required this.habits,
    required this.onHabitTapped,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: const PageStorageKey<String>('paused-habits'),
        tilePadding: const EdgeInsets.symmetric(horizontal: 4),
        childrenPadding: const EdgeInsets.only(top: 8),
        leading: const Icon(Icons.pause_circle_outline, size: 21),
        title: Text(
          'Paused (${habits.length})',
          style: TextStyle(
            color: context.colors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        iconColor: context.colors.textSecondary,
        collapsedIconColor: context.colors.textSecondary,
        children: [
          for (final habit in habits)
            InactiveHabitTile(habit: habit, onTap: () => onHabitTapped(habit)),
        ],
      ),
    );
  }
}
