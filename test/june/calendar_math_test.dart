import 'package:ever_cal/june/calendar_math.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('monthGrid March 2026 starts Mon 23 Feb and has 42 days', () {
    final g = monthGrid(DateTime(2026, 3));
    expect(g.first, DateTime(2026, 2, 23));
    expect(g.last, DateTime(2026, 4, 5));
    expect(g, hasLength(42));
  });

  test('monthGrid February 2027 is exactly 28 days', () {
    final g = monthGrid(DateTime(2027, 2));
    expect(g.first, DateTime(2027, 2, 1));
    expect(g.last, DateTime(2027, 2, 28));
  });

  test('monthGrid December 2026 is 35 days', () {
    final g = monthGrid(DateTime(2026, 12));
    expect(g.first, DateTime(2026, 11, 30));
    expect(g, hasLength(35));
  });

  test('weekStart of Sun 1 Mar 2026 is Mon 23 Feb', () {
    expect(weekStart(DateTime(2026, 3, 1, 15)), DateTime(2026, 2, 23));
  });

  test('weekStart of a Monday is itself', () {
    expect(weekStart(DateTime(2026, 12, 14)), DateTime(2026, 12, 14));
  });
}
