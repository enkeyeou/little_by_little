import 'package:flutter_test/flutter_test.dart';
import 'package:little_by_little/core/utils/day_labels.dart';

void main() {
  test('pads the year, month and day', () {
    expect(dateKey(DateTime(2026, 3, 5, 23, 59)), '2026-03-05');
    expect(dateKey(DateTime(987, 12, 31)), '0987-12-31');
  });
}
