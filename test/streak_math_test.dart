import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/core/utils/streak_math.dart';

void main() {
  final today = DateTime(2026, 12, 18);
  final firstDay = DateTime(2026, 12, 1);

  /// Builds an outcomeFor from a map of "days ago" -> outcome.
  /// Days not listed have nothing due.
  DayOutcome Function(DateTime) outcomes(Map<int, DayOutcome> daysAgo) {
    return (day) {
      final ago = DateTime(
        today.year,
        today.month,
        today.day,
      ).difference(DateTime(day.year, day.month, day.day)).inDays;
      return daysAgo[ago] ?? const DayOutcome(due: 0, met: 0);
    };
  }

  const done = DayOutcome(due: 3, met: 3);
  const partial = DayOutcome(due: 3, met: 1);

  group('calculateOverallStreak', () {
    test('counts consecutive complete days including today', () {
      final streak = calculateOverallStreak(
        today: today,
        firstDay: firstDay,
        outcomeFor: outcomes({0: done, 1: done, 2: done, 3: partial}),
      );
      expect(streak, 3);
    });

    test('unfinished today does not reset the streak', () {
      final streak = calculateOverallStreak(
        today: today,
        firstDay: firstDay,
        outcomeFor: outcomes({0: partial, 1: done, 2: done}),
      );
      expect(streak, 2);
    });

    test('a missed day in the past ends the streak', () {
      final streak = calculateOverallStreak(
        today: today,
        firstDay: firstDay,
        outcomeFor: outcomes({0: done, 1: partial, 2: done, 3: done}),
      );
      expect(streak, 1);
    });

    test('days with nothing due are skipped, not counted or breaking', () {
      final streak = calculateOverallStreak(
        today: today,
        firstDay: firstDay,
        outcomeFor: outcomes({0: done, 2: done, 3: done}),
      );
      expect(streak, 3);
    });

    test('stops at the first day habits existed', () {
      final streak = calculateOverallStreak(
        today: today,
        firstDay: DateTime(2026, 12, 16),
        outcomeFor: outcomes({0: done, 1: done, 2: done, 3: done, 4: done}),
      );
      expect(streak, 3);
    });

    test('is zero when nothing is scheduled', () {
      final streak = calculateOverallStreak(
        today: today,
        firstDay: firstDay,
        outcomeFor: outcomes({}),
      );
      expect(streak, 0);
    });

    test('is zero when today and yesterday are both incomplete', () {
      final streak = calculateOverallStreak(
        today: today,
        firstDay: firstDay,
        outcomeFor: outcomes({0: partial, 1: partial, 2: done}),
      );
      expect(streak, 0);
    });
  });
}