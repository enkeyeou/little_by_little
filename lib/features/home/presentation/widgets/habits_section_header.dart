import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';

/// The "Your habits" title, today's count and the add button.
class HabitsSectionHeader extends StatelessWidget {
  final int count;
  final VoidCallback? onAddHabit;

  const HabitsSectionHeader({super.key, required this.count, this.onAddHabit});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // The title and count scale down together if the line gets
        // tight, so the button never gets squeezed off a narrow screen.
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Your habits',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(width: 10),
                Text(
                  '$count ${count == 1 ? 'habit' : 'habits'}',
                  maxLines: 1,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (onAddHabit != null) ...[
          const SizedBox(width: 12),
          FilledButton.icon(
            onPressed: onAddHabit,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add habit'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.background,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: const StadiumBorder(),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
