import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';

/// Shown when no habit is due today.
class NoHabitsCard extends StatelessWidget {
  final VoidCallback? onAddHabit;

  const NoHabitsCard({super.key, required this.onAddHabit});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.spa_outlined, color: AppColors.primary, size: 40),
          const SizedBox(height: 16),
          const Text(
            'Start small. Grow steadily.',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Your habits will appear here. Begin with one small thing you'd like to do consistently.",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          if (onAddHabit != null) ...[
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: onAddHabit,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add your first habit'),
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            ),
          ],
        ],
      ),
    );
  }
}
