import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/core/utils/day_labels.dart';

void main() {
  final today = DateTime(2026, 12, 18);

  group('describeDay', () {
    test('labels today and yesterday', () {
      expect(describeDay(DateTime(2026, 12, 18), today: today), 'Today');
      expect(describeDay(DateTime(2026, 12, 17), today: today), 'Yesterday');
    });

    test('ignores the time of day', () {
      expect(
        describeDay(DateTime(2026, 12, 18, 23, 59), today: today),
        'Today',
      );
    });

    test('uses weekday, month and day for earlier days', () {
      // 2026-12-14 is a Monday.
      expect(describeDay(DateTime(2026, 12, 14), today: today), 'Mon, Dec 14');
      expect(describeDay(DateTime(2026, 11, 1), today: today), 'Sun, Nov 1');
    });

    test('adds the year when it differs from the current year', () {
      expect(
        describeDay(DateTime(2025, 12, 31), today: today),
        'Wed, Dec 31, 2025',
      );
    });
  });
}
