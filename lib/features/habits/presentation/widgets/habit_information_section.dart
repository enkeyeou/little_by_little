import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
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
    final goal = habit.counterGoal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Habit information',
          style: TextStyle(
            color: context.colors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              _buildRow(context, 'Tracking type', _getTrackingDescription()),
              _buildRow(context, 'Schedule', _getScheduleDescription()),
              if (habit.trackingType == TrackingType.counter)
                _buildRow(
                  context,
                  'Counter goal',
                  goal == null
                      ? 'No goal set'
                      : '$goal ${habit.counterUnit} '
                            '${habit.counterGoalPeriod.name}',
                ),
              _buildRow(
                context,
                'Created on',
                MaterialLocalizations.of(context)
                    .formatMediumDate(habit.createdAt),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRow(BuildContext context, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(color: context.colors.textSecondary, fontSize: 14),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: context.colors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
