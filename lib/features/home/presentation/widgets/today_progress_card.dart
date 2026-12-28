import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../habits/domain/models/habit.dart';
import '../../../habits/domain/models/habit_progress.dart';
import 'habit_progress_calendar.dart';

class TodayProgressCard extends StatelessWidget {
  final int completedHabits;
  final int scheduledHabits;
  final List<Habit> habits;
  final List<HabitProgress> progressHistory;
  final DateTime today;

  const TodayProgressCard({
    super.key,
    required this.completedHabits,
    required this.scheduledHabits,
    required this.habits,
    required this.progressHistory,
    required this.today,
  });

  @override
  Widget build(BuildContext context) {
    final hasScheduledHabits = scheduledHabits > 0;
    final progress = hasScheduledHabits
        ? completedHabits / scheduledHabits
        : 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's progress",
                      style: TextStyle(
                        color: context.colors.textSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (hasScheduledHabits)
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '$completedHabits / $scheduledHabits',
                              style: TextStyle(
                                color: context.colors.textPrimary,
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(
                              text: '  habits completed',
                              style: TextStyle(
                                color: context.colors.textSecondary,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Text(
                        'No habits scheduled for today',
                        style: TextStyle(
                          color: context.colors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),
              if (hasScheduledHabits) ...[
                const SizedBox(width: 12),
                _ProgressRing(progress: progress),
              ],
            ],
          ),
          const SizedBox(height: 18),

          HabitProgressCalendar(
            habits: habits,
            progressHistory: progressHistory,
            today: today,
          ),
        ],
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  final double progress;

  const _ProgressRing({required this.progress});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: progress),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => CircularProgressIndicator(
                value: value,
                strokeWidth: 5,
                strokeCap: StrokeCap.round,
                backgroundColor: context.colors.surfaceElevated,
                color: context.colors.primary,
              ),
            ),
          ),
          Text(
            '${(progress * 100).round()}%',
            style: TextStyle(
              color: context.colors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
