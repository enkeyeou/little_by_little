import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/utils/calendar_dates.dart';
import '../../../../core/utils/day_labels.dart';
import 'habit_day_status.dart';

class HabitWeekProgress extends StatelessWidget {
  final DateTime weekStart;
  final DateTime today;
  final HabitDayStatus Function(DateTime date) statusForDate;
  final int? Function(DateTime date) countForDate;
  final String counterUnit;
  final bool isCounter;

  const HabitWeekProgress({
    super.key,
    required this.weekStart,
    required this.today,
    required this.statusForDate,
    required this.countForDate,
    required this.counterUnit,
    required this.isCounter,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(7, (index) {
        final date = addDays(weekStart, index);
        final status = statusForDate(date);
        final count = isCounter ? countForDate(date) : null;
        final weekday = CalendarDates.weekdayAbbreviations[index];
        final label =
            '$weekday ${date.month}/${date.day}: ${status.label}'
            '${count == null ? '' : ', $count $counterUnit'}';

        return Expanded(
          child: Semantics(
            label: label,
            child: Tooltip(
              message: label,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    weekday,
                    style: TextStyle(
                      color: DateUtils.isSameDay(date, today)
                          ? context.colors.textPrimary
                          : context.colors.textMuted,
                      fontSize: 10,
                      fontWeight: DateUtils.isSameDay(date, today)
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _buildIndicator(context, status, count),
                  const SizedBox(height: 2),
                  Text(
                    '${date.day}',
                    style: TextStyle(
                      color: context.colors.textMuted,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildIndicator(
    BuildContext context,
    HabitDayStatus status,
    int? count,
  ) {
    final isCompleted = status == HabitDayStatus.completed;
    final color = switch (status) {
      HabitDayStatus.completed => context.colors.primary,
      HabitDayStatus.missed => context.colors.danger,
      HabitDayStatus.upcoming => context.colors.textMuted,
      HabitDayStatus.notScheduled ||
      HabitDayStatus.today => context.colors.border,
    };

    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: isCompleted
            ? context.colors.primary
            : color.withValues(
                alpha: status == HabitDayStatus.notScheduled ? 0.3 : 0.16,
              ),
        shape: BoxShape.circle,
        border: isCompleted
            ? null
            : Border.all(color: color.withValues(alpha: 0.75)),
      ),
      alignment: Alignment.center,
      child: switch (status) {
        HabitDayStatus.completed => Icon(
          Icons.check_rounded,
          size: 20,
          color: context.colors.background,
        ),
        HabitDayStatus.missed => Icon(
          Icons.close_rounded,
          size: 16,
          color: color,
        ),
        HabitDayStatus.upcoming => Icon(
          Icons.circle_outlined,
          size: 13,
          color: color,
        ),
        HabitDayStatus.notScheduled || HabitDayStatus.today =>
          isCounter && count != null
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$count',
                    style: TextStyle(
                      color: context.colors.textSecondary,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              : null,
      },
    );
  }
}
