import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/habit.dart';

/// How the habit is tracked, when it is due and when it was created.
class HabitInformationSection extends StatelessWidget {
  final Habit habit;

  const HabitInformationSection({super.key, required this.habit});

  String _getScheduleDescription() {
    switch (habit.scheduleType) {
      case HabitScheduleType.everyDay:
        return 'Every day';

      case HabitScheduleType.selectedDays:
        const days = [
          'Monday',
          'Tuesday',
          'Wednesday',
          'Thursday',
          'Friday',
          'Saturday',
          'Sunday',
        ];

        // Week order, starting on Sunday like the habit form.
        final selected = habit.selectedWeekdays.toList()
          ..sort((a, b) => (a % 7).compareTo(b % 7));

        return selected.map((day) => days[day - 1]).join(', ');

      case HabitScheduleType.everyNDays:
        return 'Every ${habit.everyNDays} days';

      case HabitScheduleType.weeklyTarget:
        return '${habit.weeklyTarget} times per week';
    }
  }

  String _getTrackingDescription() {
    return habit.trackingType == TrackingType.completion
        ? 'Completion-based'
        : 'Counter-based';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Habit information',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 16),

        _buildInfoCard(
          icon: Icons.track_changes_outlined,
          title: 'Tracking type',
          value: _getTrackingDescription(),
        ),

        const SizedBox(height: 12),

        _buildInfoCard(
          icon: Icons.calendar_today_outlined,
          title: 'Schedule',
          value: _getScheduleDescription(),
        ),

        if (habit.trackingType == TrackingType.counter) ...[
          const SizedBox(height: 12),
          _buildInfoCard(
            icon: Icons.flag_outlined,
            title: 'Counter goal',
            value: habit.counterGoal == null
                ? 'No goal set'
                : '${habit.counterGoal} ${habit.counterUnit} '
                      '${habit.counterGoalPeriod.name}',
          ),
        ],

        const SizedBox(height: 12),

        _buildInfoCard(
          icon: Icons.event_outlined,
          title: 'Created on',
          value:
              '${habit.createdAt.month}/${habit.createdAt.day}/${habit.createdAt.year}',
        ),
      ],
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
