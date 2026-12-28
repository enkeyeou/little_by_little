import 'package:material_ui/material_ui.dart';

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
          child: Text(
            greetingFor(now),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        if (streak > 0) ...[const SizedBox(width: 8), StreakChip(days: streak)],
      ],
    );
  }
}
