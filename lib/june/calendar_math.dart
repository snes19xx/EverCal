/// calendar_math.dart
///
/// Monday-first date helpers shared by the month grid, week view and picker.

import '../models.dart';

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime weekStart(DateTime d) =>
    DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday));

// The fewest whole Monday-first weeks that cover the month.
List<DateTime> monthGrid(DateTime month) {
  final first = DateTime(month.year, month.month, 1);
  final last = DateTime(month.year, month.month + 1, 0);
  final start = weekStart(first);
  final lastWeek = weekStart(last);
  final end = DateTime(lastWeek.year, lastWeek.month, lastWeek.day + 6);
  // I count in UTC so a daylight saving change can't drop a day.
  final days =
      DateTime.utc(
        end.year,
        end.month,
        end.day,
      ).difference(DateTime.utc(start.year, start.month, start.day)).inDays +
      1;
  return [
    for (var i = 0; i < days; i++)
      DateTime(start.year, start.month, start.day + i),
  ];
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

// Midnight to midnight, a day or more: how ICS writes VALUE=DATE events.
bool isAllDay(CalendarEvent e) {
  final s = e.startTime;
  final t = e.endTime;
  final midnight = s.hour == 0 && s.minute == 0 && t.hour == 0 && t.minute == 0;
  return midnight && !dayOf(t).isBefore(DateTime(s.year, s.month, s.day + 1));
}
