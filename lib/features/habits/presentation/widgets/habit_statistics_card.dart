import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
import '../../domain/habit_detail_stats.dart';
import '../../domain/models/habit.dart';

/// Totals and streaks for one habit.
class HabitStatisticsCard extends StatelessWidget {
  final HabitDetailStats stats;

  const HabitStatisticsCard({super.key, required this.stats});

  String _streakLabel(int streak) {
    final unit = stats.usesWeeklyStreak() ? 'week' : 'day';
    return '$streak ${streak == 1 ? unit : '${unit}s'}';
  }

  @override
  Widget build(BuildContext context) {
    final habit = stats.habit;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          _buildStatRow(
            context,
            habit.trackingType == TrackingType.completion
                ? 'Total completions'
                : 'Total ${habit.counterUnit}',
            stats.totalCompletions().toString(),
          ),
          const SizedBox(height: 12),

          if (habit.trackingType == TrackingType.counter) ...[
            _buildStatRow(
              context,
              'Highest in a day',
              '${stats.highestDailyCount()} ${habit.counterUnit}',
            ),
            const SizedBox(height: 12),
          ],

          _buildStatRow(
            context,
            'Current streak',
            _streakLabel(stats.currentStreak()),
          ),
          const SizedBox(height: 12),

          _buildStatRow(
            context,
            'Best streak',
            _streakLabel(stats.bestStreak()),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(BuildContext context, String label, String value) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: context.colors.textSecondary, fontSize: 14),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: context.colors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
