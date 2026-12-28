import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';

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
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(Icons.spa_outlined, color: context.colors.primary, size: 40),
          const SizedBox(height: 16),
          Text(
            'Start small. Grow steadily.',
            style: TextStyle(
              color: context.colors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add one small thing you want to do regularly.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.colors.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          if (onAddHabit != null) ...[
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: onAddHabit,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add your first habit'),
            ),
          ],
        ],
      ),
    );
  }
}
