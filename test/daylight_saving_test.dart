// These pass in any timezone, but only catch mistakes in one that changes its
// clocks. CI also runs them with TZ=America/New_York, where clocks go forward
// on March 8 and back on November 1, 2026.
import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/core/utils/calendar_dates.dart';
import 'package:little_by_little/core/utils/day_labels.dart';
import 'package:little_by_little/features/habits/domain/models/habit.dart';
import 'package:material_ui/material_ui.dart';

Habit _everyOtherDay(DateTime createdAt) => Habit(
  id: 'a',
  name: 'Stretch',
  emoji: '',
  color: const Color(0xFF80CFA0),
  trackingType: TrackingType.completion,
  scheduleType: HabitScheduleType.everyNDays,
  everyNDays: 2,
  createdAt: createdAt,
);

/// Which of the [count] days starting at [start] the habit is due, as offsets.
List<int> _dueDays(Habit habit, DateTime start, int count) => [
  for (var i = 0; i < count; i++)
    if (habit.isScheduledFor(DateTime(start.year, start.month, start.day + i)))
      i,
];

void main() {
  group('every N days', () {
    test('stays on every other day when clocks go forward', () {
      final start = DateTime(2026, 3, 6);

      expect(_dueDays(_everyOtherDay(start), start, 8), [0, 2, 4, 6]);
    });

    test('stays on every other day when clocks go back', () {
      final start = DateTime(2026, 10, 30);

      expect(_dueDays(_everyOtherDay(start), start, 8), [0, 2, 4, 6]);
    });
  });

  group('calendar arithmetic', () {
    test('adding days lands on midnight of the right date', () {
      expect(addDays(DateTime(2026, 3, 8), 1), DateTime(2026, 3, 9));
      expect(addDays(DateTime(2026, 11, 1), 1), DateTime(2026, 11, 2));
      expect(addDays(DateTime(2026, 3, 9), -1), DateTime(2026, 3, 8));
      expect(addDays(DateTime(2026, 12, 31, 23), 1), DateTime(2027, 1, 1));
    });

    test('a week starts on Sunday across a clock change', () {
      expect(
        CalendarDates.startOfWeek(DateTime(2026, 3, 14)),
        DateTime(2026, 3, 8),
      );
      expect(
        CalendarDates.startOfWeek(DateTime(2026, 11, 7)),
        DateTime(2026, 11, 1),
      );
    });

    test('a week label ends on Saturday across a clock change', () {
      expect(
        CalendarDates.weekRangeLabel(DateTime(2026, 11, 1)),
        'Nov 1 – Nov 7',
      );
    });
  });
}
