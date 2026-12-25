import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';

/// Small pill shown beside the greeting, e.g. "6d streak".
class StreakChip extends StatelessWidget {
  final int days;

  const StreakChip({super.key, required this.days});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$days day streak',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.spa_rounded, size: 14, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              '${days}d streak',
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
