import 'dart:convert';
import 'dart:io';

import 'package:ever_cal/models.dart';
import 'package:ever_cal/services/events.dart';
import 'package:ever_cal/services/ics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('evercal_events'));
  tearDown(() => tmp.deleteSync(recursive: true));

  final now = DateTime.now();
  final first = DateTime(now.year, now.month, 1, 10);
  DateTime day(int i) => DateTime(first.year, first.month, first.day + i, 10);

  EventMap daily() {
    final e = CalendarEvent(
      id: 'man_a',
      title: 'Run',
      startTime: first,
      endTime: first.add(const Duration(hours: 1)),
      rrule: 'FREQ=DAILY',
    );
    final map = <DateTime, List<CalendarEvent>>{
      DateTime(first.year, first.month, first.day): [e],
    };
    generateRecurrences(
      map,
      e,
      e.rrule!,
      DateTime(now.year - 1),
      DateTime(now.year + 2),
    );
    return map;
  }

  List<DateTime> shown(EventMap m) => [
    for (final l in m.values)
      for (final e in l)
        if (!e.isHidden) e.startTime,
  ]..sort();

  CalendarEvent at(EventMap m, DateTime t) =>
      m.values.expand((l) => l).firstWhere((e) => e.startTime == t);

  group('manual delete', () {
    test('one leaves the others', () {
      final m = daily();
      final before = shown(m).length;
      deleteManual(m, at(m, day(2)), 'one');
      expect(shown(m), isNot(contains(day(2))));
      expect(shown(m), containsAll([day(1), day(3)]));
      expect(shown(m).length, before - 1);
    });

    test('following keeps what came before', () {
      final m = daily();
      deleteManual(m, at(m, day(3)), 'following');
      expect(shown(m), [day(0), day(1), day(2)]);
    });

    test('all clears the series', () {
      final m = daily();
      deleteManual(m, at(m, day(3)), 'all');
      expect(shown(m), isEmpty);
    });
  });

  group('imports', () {
    Map<String, dynamic> item(String id, int d) => {
      'id': id,
      'title': 'Class',
      'startTime': '2026-03-0${d}T10:00:00.000',
      'endTime': '2026-03-0${d}T11:00:00.000',
    };

    File series() => File('${tmp.path}/a.json')
      ..writeAsStringSync(
        json.encode([
          item('x', 1),
          item('x_r1', 2),
          item('x_r2', 3),
          item('other', 2),
        ]),
      );

    List<String> ids(File f) => [
      for (final e in json.decode(f.readAsStringSync())) e['id'],
    ];

    for (final (scope, left) in [
      ('one', ['x', 'x_r2', 'other']),
      ('following', ['x', 'other']),
      ('all', ['other']),
    ]) {
      test('delete $scope', () async {
        final f = series();
        final e = CalendarEvent.fromJson(item('x_r1', 2), 'a.json');
        expect(await deleteImported(f, e, scope), isTrue);
        expect(ids(f), left);
      });
    }

    test(
      'a broken file does not hide the rest, and ids are filled in',
      () async {
        series();
        File('${tmp.path}/broken.json').writeAsStringSync('{oops');
        File(
          '${tmp.path}/old.json',
        ).writeAsStringSync(json.encode([item('', 5)]));
        final m = await loadImports(tmp);
        expect(m[DateTime(2026, 3, 2)], hasLength(2));
        expect(m[DateTime(2026, 3, 5)]!.single.id, startsWith('imp_'));
        expect(m[DateTime(2026, 3, 5)]!.single.sourceId, 'old.json');
      },
    );

    test('an ics file comes back as events', () async {
      final d = '${now.year}0310';
      final ics = File('${tmp.path}/in.ics')
        ..writeAsStringSync(
          'BEGIN:VCALENDAR\r\nBEGIN:VEVENT\r\nUID:1\r\nSUMMARY:Talk\r\n'
          'DTSTART:${d}T100000\r\nDTEND:${d}T110000\r\n'
          'END:VEVENT\r\nEND:VCALENDAR\r\n',
        );
      final dir = Directory('${tmp.path}/imports')..createSync();
      await importIcs(ics, 'my:cal.ics', dir);
      final name = dir.listSync().single.uri.pathSegments.last;
      expect(name, matches(r'^my_cal_\d{8}_\d{6}\.json$'));
      final m = await loadImports(dir);
      expect(m[DateTime(now.year, 3, 10)]!.single.title, 'Talk');
    });
  });
}
