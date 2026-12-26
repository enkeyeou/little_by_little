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
        HabitOptionGrid(
          children: _scheduleTypes.map((schedule) {
            final isSelected = scheduleType == schedule;

            return HabitOptionButton(
              label: schedule,
              icon: isSelected ? Icons.check : null,
              selected: isSelected,
              onTap: () => onScheduleTypeChanged(schedule),
            );
          }).toList(),
        ),
        if (scheduleType == 'Selected days') ...[
          const SizedBox(height: 20),
          const HabitFieldLabel('Choose your days'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(
              CalendarDates.weekdayAbbreviations.length,
              (index) => FilterChip(
                label: Text(CalendarDates.weekdayAbbreviations[index]),
                selected: selectedWeekdays.contains(_weekdayValues[index]),
                showCheckmark: false,
                backgroundColor: AppColors.surfaceElevated,
                selectedColor: AppColors.primary.withValues(alpha: 0.16),
                side: BorderSide(
                  color: selectedWeekdays.contains(_weekdayValues[index])
                      ? AppColors.primary
                      : AppColors.border,
                ),
                onSelected: (_) => onWeekdayToggled(_weekdayValues[index]),
              ),
            ),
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
          const SizedBox(height: 20),
          const HabitFieldLabel('Repeat every'),
          Row(
            children: [
              IconButton(
                onPressed: everyNDays > 2
                    ? () => onEveryNDaysChanged(everyNDays - 1)
                    : null,
                icon: const Icon(Icons.remove),
              ),
              Flexible(
                child: Text(
                  '$everyNDays days',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: everyNDays < 30
                    ? () => onEveryNDaysChanged(everyNDays + 1)
                    : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          Text(
            'Choose a repeat interval from 2 to 30 days.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
        if (scheduleType == 'Weekly target') ...[
          const SizedBox(height: 20),
          const HabitFieldLabel('How many times per week?'),
          Row(
            children: [
              IconButton(
                onPressed: weeklyTarget > 1
                    ? () => onWeeklyTargetChanged(weeklyTarget - 1)
                    : null,
                icon: const Icon(Icons.remove),
              ),
              Flexible(
                child: Text(
                  '$weeklyTarget times per week',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: weeklyTarget < 7
                    ? () => onWeeklyTargetChanged(weeklyTarget + 1)
                    : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          Text(
            'Complete this habit at least this many times each week.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ],
    );
  }
}
