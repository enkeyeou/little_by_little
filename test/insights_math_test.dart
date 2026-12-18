import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/core/utils/insights_math.dart';
import 'package:little_by_little/core/utils/streak_math.dart';

void main() {
  final today = DateTime(2026, 12, 18);
  final firstDay = DateTime(2026, 12, 1);

  const done = DayOutcome(due: 3, met: 3);
  const partial = DayOutcome(due: 4, met: 2);
  const empty = DayOutcome(due: 0, met: 0);

  /// Maps "days ago" to an outcome; unlisted days have nothing due.
  DayOutcome Function(DateTime) outcomes(Map<int, DayOutcome> daysAgo) {
    return (day) {
      final ago = today.difference(DateTime(day.year, day.month, day.day));
      return daysAgo[ago.inDays] ?? empty;
    };
  }

  group('buildDailyStats', () {
    test('returns the requested number of days, oldest first', () {
      final stats = buildDailyStats(
        today: today,
        days: 7,
        outcomeFor: outcomes({}),
      );
      expect(stats.length, 7);
      expect(stats.first.day, DateTime(2026, 12, 12));
      expect(stats.last.day, today);
    });

    test('rate is null when nothing was due and a fraction otherwise', () {
      final stats = buildDailyStats(
        today: today,
        days: 3,
        outcomeFor: outcomes({0: partial, 1: done}),
      );
      expect(stats[0].rate, null);
      expect(stats[1].rate, 1.0);
      expect(stats[2].rate, 0.5);
    });
  });

  group('completionRate', () {
    test('is null when nothing was due', () {
      final stats = buildDailyStats(
        today: today,
        days: 7,
        outcomeFor: outcomes({}),
      );
      expect(completionRate(stats, today: today), null);
    });

    test('adds up met and due across days', () {
      final stats = buildDailyStats(
        today: today,
        days: 3,
        outcomeFor: outcomes({1: done, 2: partial}),
      );
      // (3 + 2) met of (3 + 4) due.
      expect(completionRate(stats, today: today), closeTo(5 / 7, 0.0001));
    });

    test('leaves out an unfinished today', () {
      final stats = buildDailyStats(
        today: today,
        days: 3,
        outcomeFor: outcomes({0: partial, 1: done}),
      );
      expect(completionRate(stats, today: today), 1.0);
    });

    test('includes today once it is complete', () {
      final stats = buildDailyStats(
        today: today,
        days: 2,
        outcomeFor: outcomes({0: done, 1: partial}),
      );
      expect(completionRate(stats, today: today), closeTo(5 / 7, 0.0001));
    });
  });

  group('calculateBestStreak', () {
    test('finds the longest run, not the current one', () {
      final best = calculateBestStreak(
        today: today,
        firstDay: firstDay,
        outcomeFor: outcomes({
          0: done,
          1: partial,
          4: done,
          5: done,
          6: done,
          7: done,
          8: partial,
          9: done,
        }),
      );
      expect(best, 4);
    });

    test('skips days with nothing due without breaking the run', () {
      final best = calculateBestStreak(
        today: today,
        firstDay: firstDay,
        outcomeFor: outcomes({0: done, 2: done, 3: done}),
      );
      expect(best, 3);
    });

    test('an unfinished today neither breaks nor extends a run', () {
      final best = calculateBestStreak(
        today: today,
        firstDay: firstDay,
        outcomeFor: outcomes({0: partial, 1: done, 2: done}),
      );
      expect(best, 2);
    });

    test('is zero when nothing was ever due', () {
      final best = calculateBestStreak(
        today: today,
        firstDay: firstDay,
        outcomeFor: outcomes({}),
      );
      expect(best, 0);
    });

    test('ignores days before the first day', () {
      final best = calculateBestStreak(
        today: today,
        firstDay: DateTime(2026, 12, 16),
        outcomeFor: outcomes({0: done, 1: done, 2: done, 3: done, 4: done}),
      );
      expect(best, 3);
    });
  });
}
