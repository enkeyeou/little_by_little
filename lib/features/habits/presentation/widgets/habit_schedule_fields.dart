import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/calendar_dates.dart';
import 'habit_form_style.dart';

class HabitScheduleFields extends StatelessWidget {
  final String scheduleType;
  final Set<int> selectedWeekdays;
  final int everyNDays;
  final int weeklyTarget;
  final bool showScheduleError;
  final ValueChanged<String> onScheduleTypeChanged;
  final ValueChanged<int> onWeekdayToggled;
  final ValueChanged<int> onEveryNDaysChanged;
  final ValueChanged<int> onWeeklyTargetChanged;

  const HabitScheduleFields({
    super.key,
    required this.scheduleType,
    required this.selectedWeekdays,
    required this.everyNDays,
    required this.weeklyTarget,
    required this.showScheduleError,
    required this.onScheduleTypeChanged,
    required this.onWeekdayToggled,
    required this.onEveryNDaysChanged,
    required this.onWeeklyTargetChanged,
  });

  static const _scheduleTypes = [
    'Every day',
    'Selected days',
    'Every N days',
    'Weekly target',
  ];

  static const _weekdayValues = [
    DateTime.sunday,
    DateTime.monday,
    DateTime.tuesday,
    DateTime.wednesday,
    DateTime.thursday,
    DateTime.friday,
    DateTime.saturday,
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HabitFieldLabel('Frequency'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final schedule in _scheduleTypes)
              HabitChoiceChip(
                label: schedule,
                selected: scheduleType == schedule,
                onTap: () => onScheduleTypeChanged(schedule),
              ),
          ],
        ),
        if (scheduleType == 'Selected days') ...[
          const SizedBox(height: 24),
          const HabitFieldLabel('Choose your days'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (index, day)
                  in CalendarDates.weekdayAbbreviations.indexed)
                HabitChoiceChip(
                  label: day,
                  selected: selectedWeekdays.contains(_weekdayValues[index]),
                  onTap: () => onWeekdayToggled(_weekdayValues[index]),
                ),
            ],
          ),
          if (showScheduleError && selectedWeekdays.isEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Please select at least one day.',
              style: TextStyle(color: AppColors.danger, fontSize: 12),
            ),
          ],
        ],
        if (scheduleType == 'Every N days') ...[
          const SizedBox(height: 12),
          HabitStepperTile(
            icon: Icons.repeat_rounded,
            label: 'Repeat every',
            value: '$everyNDays days',
            onDecrease: everyNDays > 2
                ? () => onEveryNDaysChanged(everyNDays - 1)
                : null,
            onIncrease: everyNDays < 30
                ? () => onEveryNDaysChanged(everyNDays + 1)
                : null,
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose a repeat interval from 2 to 30 days.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
        if (scheduleType == 'Weekly target') ...[
          const SizedBox(height: 12),
          HabitStepperTile(
            icon: Icons.flag_outlined,
            label: 'Weekly goal',
            value: weeklyTarget == 1
                ? '1 time per week'
                : '$weeklyTarget times per week',
            onDecrease: weeklyTarget > 1
                ? () => onWeeklyTargetChanged(weeklyTarget - 1)
                : null,
            onIncrease: weeklyTarget < 7
                ? () => onWeeklyTargetChanged(weeklyTarget + 1)
                : null,
          ),
          const SizedBox(height: 8),
          const Text(
            'Complete this habit at least this many times each week.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ],
    );
  }
}
