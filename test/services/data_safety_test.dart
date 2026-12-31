import 'dart:convert';
import 'dart:io';

import 'package:ever_cal/models.dart';
import 'package:ever_cal/services/events.dart';
import 'package:ever_cal/services/ics.dart';
import 'package:ever_cal/services/storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('evercal_safety'));
  tearDown(() => tmp.deleteSync(recursive: true));

  final y = DateTime.now().year;

  CalendarEvent ev(DateTime s, {String? notes, String? rule, String? id}) =>
      CalendarEvent(
        id: id ?? 'man_1',
        title: 'Talk',
        startTime: s,
        endTime: s.add(const Duration(hours: 1)),
        description: notes,
        rrule: rule,
      );

  EventMap mapOf(List<CalendarEvent> events) => {
    for (final e in events)
      DateTime(e.startTime.year, e.startTime.month, e.startTime.day): [e],
  };

  EventMap reload(EventMap m) =>
      parseIcs(eventsToIcs(m), source: EventSource.manual, sourceId: 'manual');

  test('settings survive overlapping writes', () async {
    final s = Storage(tmp);
    await s.updateSettings({
      'plates': {'1': 'a.jpg'},
    });
    for (var i = 0; i < 30; i++) {
      await Future.wait([
        for (final k in ['x', 'y', 'z']) s.updateSettings({'$k$i': i}),
      ]);
    }
    expect((await s.readSettings()).length, 91);
  });

  test('unreadable settings are kept aside, not overwritten', () async {
    final s = Storage(tmp);
    s.settingsFile.writeAsStringSync('{"plates": {"1": "a.jpg"');
    await s.updateSettings({'theme_mode': 'dark'});
    expect(await s.readSettings(), {'theme_mode': 'dark'});
    expect(
      File('${s.settingsFile.path}.bad').readAsStringSync(),
      contains('a.jpg'),
    );
  });

  test('events with the same title and times are both saved', () {
    final day = DateTime(y, 3, 4);
    final m = mapOf([ev(DateTime(y, 3, 4, 9), notes: 'A')]);
    for (final notes in ['B', 'C']) {
      m[day]!.add(withFreshId(m, ev(DateTime(y, 3, 4, 9), notes: notes)));
    }
    expect(m[day]!.map((e) => e.id).toSet(), hasLength(3));
    expect(reload(m)[day]!.map((e) => e.description), ['A', 'B', 'C']);
  });

  test('ending an all-day repeat writes a date for UNTIL', () {
    final e = CalendarEvent(
      id: 'man_1',
      title: 'Leave',
      startTime: DateTime(y, 3, 4),
      endTime: DateTime(y, 3, 5),
      rrule: 'FREQ=DAILY',
    );
    final m = reload(mapOf([e]));
    deleteManual(m, m[DateTime(y, 3, 8)]!.single, 'following');
    expect(eventsToIcs(m), contains('UNTIL=${y}0307\n'));
    final back = reload(m);
    expect(back[DateTime(y, 3, 7)], hasLength(1));
    expect(back[DateTime(y, 3, 8)], isNull);
  });

  test('text fields come back as typed', () {
    const text = 'slides; notes, coffee\nsecond line\\n\nEND:VEVENT';
    final e = ev(DateTime(y, 6, 1, 10), notes: text);
    final back = reload(
      mapOf([e.copyWith(title: 'a, b; c', location: 'Room 1, East')]),
    ).values.single.single;
    expect(back.description, text);
    expect(back.title, 'a, b; c');
    expect(back.location, 'Room 1, East');
  });

  test('old events survive a save', () {
    final old = DateTime(y - 4, 6, 1, 10);
    final m = reload(reload(mapOf([ev(old)])));
    expect(m.values.single.single.startTime, old);
  });

  test('an old repeating series survives a save and still repeats', () {
    final m = reload(
      reload(mapOf([ev(DateTime(y - 4, 6, 1, 10), rule: 'FREQ=YEARLY')])),
    );
    expect(m[DateTime(y, 6, 1)], hasLength(1));
  });

  test('an old daily series still reaches this year', () {
    final m = reload(
      mapOf([ev(DateTime(y - 4, 6, 1, 10), rule: 'FREQ=DAILY')]),
    );
    expect(m[DateTime(y, 6, 1)], hasLength(1));
  });

  test('a monthly event on the 31st goes back to the 31st', () {
    final e = ev(DateTime(y, 1, 31, 10), rule: 'FREQ=MONTHLY');
    final m = mapOf([e]);
    generateRecurrences(m, e, e.rrule!, DateTime(y - 1), DateTime(y + 1));
    expect(m[DateTime(y, 3, 31)], hasLength(1));
  });

  test('a file named with _r keeps its other events', () async {
    final src = File('${tmp.path}/in.ics')
      ..writeAsStringSync(
        eventsToIcs(
          mapOf([
            for (var d = 1; d < 4; d++) ev(DateTime(y, 3, d, 10), id: 'man_$d'),
          ]),
        ),
      );
    final dir = Directory('${tmp.path}/imports')..createSync();
    await importIcs(src, 'my_recipes.ics', dir);
    final f = dir.listSync().single as File;
    final e = (await loadImports(dir))[DateTime(y, 3, 1)]!.single;
    expect(isRepeat(e.id), isFalse);
    expect(e.id, contains('my_recipes'));
    await deleteImported(f, e, 'all');
    expect(json.decode(f.readAsStringSync()), hasLength(2));
  });

  for (final rule in ['FREQ=DAILY', 'FREQ=WEEKLY', 'FREQ=WEEKLY;BYDAY=MO,TH']) {
    test('$rule keeps its hour all year', () {
      final e = ev(DateTime(y, 1, 5, 10), rule: rule);
      final m = mapOf([e]);
      generateRecurrences(m, e, rule, DateTime(y - 1), DateTime(y + 1));
      expect(
        {
          for (final l in m.values)
            for (final x in l) x.startTime.hour,
        },
        {10},
      );
      expect(
        {
          for (final l in m.values)
            for (final x in l) x.endTime.hour,
        },
        {11},
      );
    });
  }
}
