import 'package:flutter_test/flutter_test.dart';
import 'package:petrol_log/utils/service_interval.dart';

void main() {
  test('addMonths stays within the target month', () {
    expect(addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
    expect(addMonths(DateTime(2026, 8, 15, 14, 30), 6), DateTime(2027, 2, 15));
  });

  test('wholeMonthsBetween is null unless the gap is exact', () {
    expect(
        wholeMonthsBetween(DateTime(2026, 1, 31, 9), DateTime(2026, 2, 28)), 1);
    expect(wholeMonthsBetween(DateTime(2026, 1, 10), DateTime(2026, 4, 9)),
        isNull);
  });

  test('nearestMonths rounds a hand-picked gap, never below one', () {
    expect(nearestMonths(DateTime(2026, 1, 10), DateTime(2026, 4, 9)), 3);
    expect(nearestMonths(DateTime(2026, 1, 10), DateTime(2026, 1, 15)), 1);
  });
}
