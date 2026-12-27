import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/habit.dart';
import '../../domain/models/habit_icon.dart';

/// A paused or archived habit in a list. Tapping it opens its details.
class InactiveHabitTile extends StatelessWidget {
  final Habit habit;
  final VoidCallback onTap;

  const InactiveHabitTile({
    super.key,
    required this.habit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        tileColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
        leading: Icon(
          HabitIconCatalog.getByKey(habit.iconKey).icon,
          color: habit.color,
        ),
        title: Text(
          habit.name,
          style: const TextStyle(color: AppColors.textPrimary),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
