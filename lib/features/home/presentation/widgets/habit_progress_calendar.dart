import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/utils/calendar_dates.dart';
import '../../../../core/utils/day_labels.dart';
import '../../../habits/domain/habit_outcome_calculator.dart';
import '../../../habits/domain/models/habit.dart';
import '../../../habits/domain/models/habit_progress.dart';

class HabitProgressCalendar extends StatefulWidget {
  final List<Habit> habits;
  final List<HabitProgress> progressHistory;

  /// The current day, without a time.
  final DateTime today;

  const HabitProgressCalendar({
    super.key,
    required this.habits,
    required this.progressHistory,
    required this.today,
  });

  @override
  State<HabitProgressCalendar> createState() => _HabitProgressCalendarState();
}

class _HabitProgressCalendarState extends State<HabitProgressCalendar> {
  bool _isExpanded = false;

  late DateTime _focusedDate;
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();

    _showToday();
  }

  @override
  void didUpdateWidget(covariant HabitProgressCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldToday = oldWidget.today;
    if (oldToday == widget.today) return;

    // Follow the new day, unless another week or month is being browsed.
    if (_focusedDate == oldToday &&
        _visibleMonth == DateTime(oldToday.year, oldToday.month)) {
      _showToday();
    }
  }

  void _showToday() {
    _focusedDate = widget.today;
    _visibleMonth = DateTime(_focusedDate.year, _focusedDate.month);
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  void _toggleCalendar() {
    setState(() {
      _isExpanded = !_isExpanded;
    });
  }

  void _changePeriod(int direction) {
    setState(() {
      if (_isExpanded) {
        _visibleMonth = DateTime(
          _visibleMonth.year,
          _visibleMonth.month + direction,
        );
      } else {
        _focusedDate = addDays(_focusedDate, direction * 7);

        _visibleMonth = DateTime(_focusedDate.year, _focusedDate.month);
      }
    });
  }

  double _getDailyProgress(DateTime date) {
    // Otherwise a met weekly goal would fill the rest of the week in advance.
    if (date.isAfter(widget.today)) return 0;

    final scheduledHabits = widget.habits.where((habit) {
      return !_dateOnly(date).isBefore(_dateOnly(habit.createdAt)) &&
          habit.isScheduledFor(date);
    }).toList();

    if (scheduledHabits.isEmpty) return 0;

    final completedCount = scheduledHabits.where((habit) {
      return HabitOutcomeCalculator.isDoneOn(
        habit,
        date,
        widget.progressHistory,
      );
    }).length;

    return completedCount / scheduledHabits.length;
  }

  @override
  Widget build(BuildContext context) {
    final weekStart = CalendarDates.startOfWeek(_focusedDate);

    return Container(
      padding: const EdgeInsets.only(top: 18),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: _toggleCalendar,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            _monthLabel(_visibleMonth),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: context.colors.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          _isExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: context.colors.textSecondary,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _changePeriod(-1),
                icon: const Icon(Icons.chevron_left_rounded),
                color: context.colors.textSecondary,
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                onPressed: () => _changePeriod(1),
                icon: const Icon(Icons.chevron_right_rounded),
                color: context.colors.textSecondary,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),

          AnimatedSize(
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: _isExpanded ? _buildMonthView() : _buildWeekView(weekStart),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekView(DateTime weekStart) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        children: List.generate(7, (index) {
          final date = addDays(weekStart, index);

          return Expanded(
            child: Column(
              children: [
                Text(
                  CalendarDates.weekdayAbbreviations[index].toUpperCase(),
                  style: TextStyle(
                    color: context.colors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                _buildDayIndicator(date),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildMonthView() {
    final daysInMonth = CalendarDates.daysInMonth(_visibleMonth);
    final leadingDays = CalendarDates.leadingDaysInMonth(_visibleMonth);
    final totalCells = CalendarDates.weeksInMonth(_visibleMonth) * 7;

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        children: [
          Row(
            children: CalendarDates.weekdayAbbreviations.map((day) {
              return Expanded(
                child: Center(
                  child: Text(
                    day.toUpperCase(),
                    style: TextStyle(
                      color: context.colors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Column(
            children: List.generate(totalCells ~/ 7, (weekIndex) {
              return Padding(
                padding: EdgeInsets.only(
                  bottom: weekIndex == (totalCells ~/ 7) - 1 ? 0 : 10,
                ),
                child: Row(
                  children: List.generate(7, (dayIndex) {
                    final index = weekIndex * 7 + dayIndex;
                    final day = index - leadingDays + 1;

                    if (day < 1 || day > daysInMonth) {
                      return const Expanded(child: SizedBox(height: 38));
                    }

                    final date = DateTime(
                      _visibleMonth.year,
                      _visibleMonth.month,
                      day,
                    );

                    return Expanded(
                      child: Center(child: _buildDayIndicator(date)),
                    );
                  }),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildDayIndicator(DateTime date) {
    final isToday = DateUtils.isSameDay(date, widget.today);

    final progress = _getDailyProgress(date);

    return SizedBox(
      width: 38,
      height: 38,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 36,
            height: 36,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 3,
              strokeCap: StrokeCap.round,
              backgroundColor: context.colors.surfaceElevated,
              color: context.colors.primary,
            ),
          ),
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isToday
                  ? context.colors.surfaceElevated
                  : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${date.day}',
              style: TextStyle(
                color: isToday
                    ? context.colors.primary
                    : context.colors.textPrimary,
                fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _monthLabel(DateTime month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${months[month.month - 1]} ${month.year}';
  }
}
