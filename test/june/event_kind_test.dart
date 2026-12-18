import 'package:ever_cal/june/calendar_math.dart';
import 'package:ever_cal/models.dart';
import 'package:flutter_test/flutter_test.dart';

CalendarEvent ev(DateTime s, DateTime e) =>
    CalendarEvent(id: 'x', title: 'x', startTime: s, endTime: e);

void main() {
  test('midnight to midnight is all day', () {
    expect(isAllDay(ev(DateTime(2026, 12, 18), DateTime(2026, 12, 19))), isTrue);
  });
  test('a two day holiday is all day', () {
    expect(isAllDay(ev(DateTime(2026, 12, 24), DateTime(2026, 12, 26))), isTrue);
  });
  test('a timed event is not all day', () {
    expect(isAllDay(ev(DateTime(2026, 12, 18, 9), DateTime(2026, 12, 18, 10))),
        isFalse);
  });
  test('midnight start with a short duration is not all day', () {
    expect(isAllDay(ev(DateTime(2026, 12, 18), DateTime(2026, 12, 18, 1))),
        isFalse);
  });
}
