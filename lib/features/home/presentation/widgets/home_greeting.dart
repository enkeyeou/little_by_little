import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/greeting.dart';
import 'streak_chip.dart';

/// The greeting, with the overall streak once there is one.
class HomeGreeting extends StatelessWidget {
  final DateTime now;
  final int streak;

  const HomeGreeting({super.key, required this.now, required this.streak});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greetingFor(now),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Small steps still count.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (streak > 0)
          StreakChip(days: streak)
        else
          const Icon(Icons.spa_outlined, color: AppColors.primary, size: 32),
      ],
    );
  }
}
