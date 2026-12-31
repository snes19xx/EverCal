import 'dart:io';

import 'package:ever_cal/june/calendar_math.dart';
import 'package:ever_cal/models.dart';
import 'package:ever_cal/services/ics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sample = File('test/fixtures/sample.ics').readAsStringSync();

  Map<DateTime, List<CalendarEvent>> parse(String content) => parseIcs(
        content,
        source: EventSource.imported,
        sourceId: 's',
        minViewable: DateTime(2026, 1, 1),
        maxDate: DateTime(2027, 12, 31),
      );

  test('unfoldLines joins continuation lines', () {
    final lines = unfoldLines(sample);
    expect(lines, contains('SUMMARY:Seminar on spatial data science'));
  });

  test('parseIcs keys events by local date', () {
    final events = parse(sample);
    expect(events[DateTime(2026, 12, 10)]!.single.title, 'Call');
    expect(events[DateTime(2026, 12, 25)]!.single.title, 'Holiday');
  });

  test('description escapes are decoded', () {
    final call = parse(sample)[DateTime(2026, 12, 10)]!.single;
    expect(call.description, 'Line one\nline two, done');
  });

  test('weekly rrule makes 4 instances minus the exdate', () {
    final events = parse(sample);
    final seminars = events.values
        .expand((l) => l)
        .where((e) => e.title.startsWith('Seminar'))
        .map((e) => e.startTime)
        .toList()
      ..sort();
    expect(seminars, [
      DateTime(2026, 12, 7, 10),
      DateTime(2026, 12, 14, 10),
      DateTime(2026, 12, 16, 10),
    ]);
  });

  test('fnv1aHex is stable', () {
    expect(fnv1aHex('abc'), fnv1aHex('abc'));
    expect(fnv1aHex('abc'), hasLength(8));
    expect(fnv1aHex('abc'), isNot(fnv1aHex('abd')));
  });

  test('mergeEventMaps drops duplicate ids on the same day', () {
    final e = CalendarEvent(
        id: 'x',
        title: 't',
        startTime: DateTime(2026, 12, 1, 9),
        endTime: DateTime(2026, 12, 1, 10));
    final d = DateTime(2026, 12, 1);
    final merged = mergeEventMaps({
      d: [e]
    }, {
      d: [e]
    });
    expect(merged[d], hasLength(1));
  });

  test('eventsToIcs then parseIcs round-trips title, start and end', () {
    final e = CalendarEvent(
        id: 'm1',
        title: 'Office hours',
        startTime: DateTime(2026, 12, 3, 14),
        endTime: DateTime(2026, 12, 3, 15, 30),
        location: 'Room 5');
    final ics = eventsToIcs({
      DateTime(2026, 12, 3): [e]
    });
    final back = parse(ics)[DateTime(2026, 12, 3)]!.single;
    expect(back.title, 'Office hours');
    expect(back.startTime, e.startTime);
    expect(back.endTime, e.endTime);
    expect(back.location, 'Room 5');
  });

  test('an all-day event is written as dates and comes back all day', () {
    final e = CalendarEvent(
        id: 'm1',
        title: 'Conference',
        startTime: DateTime(2026, 12, 3),
        endTime: DateTime(2026, 12, 6),
        rrule: 'FREQ=YEARLY',
        exceptionDates: [DateTime(2027, 12, 3)]);
    final ics = eventsToIcs({
      DateTime(2026, 12, 3): [e]
    });
    expect(ics, contains('DTSTART;VALUE=DATE:20261203\n'));
    expect(ics, contains('DTEND;VALUE=DATE:20261206\n'));
    expect(ics, contains('EXDATE;VALUE=DATE:20271203\n'));
    final back = parse(ics)[DateTime(2026, 12, 3)]!.single;
    expect(isAllDay(back), isTrue);
    expect(back.startTime, e.startTime);
    expect(back.endTime, e.endTime);
    expect(back.exceptionDates, e.exceptionDates);
  });

  test('a date with no end lasts that day', () {
    final e = parse('BEGIN:VEVENT\nSUMMARY:Holiday\n'
            'DTSTART;VALUE=DATE:20261225\nEND:VEVENT')[DateTime(2026, 12, 25)]!
        .single;
    expect(e.endTime, DateTime(2026, 12, 26));
    expect(isAllDay(e), isTrue);
  });

  test('a fold at a space keeps the space', () {
    final lines = unfoldLines('SUMMARY:Seminar on spatial\r\n  data science\r\n');
    expect(lines, ['SUMMARY:Seminar on spatial data science']);
  });
}
