import 'dart:io';

import 'package:ever_cal/services/khal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('extractCalendarPaths reads every path line', () {
    final paths = extractCalendarPaths([
      '[calendars]',
      '[[home]]',
      'path = ~/.calendars/home',
      '# path = /ignored',
      '[[work]]',
      "path = '/data/work'",
    ], home: '/h');
    expect(paths, ['/h/.calendars/home', '/data/work']);
  });

  test('expandHomeAndEnv expands tilde and HOME forms', () {
    expect(expandHomeAndEnv('~/cal', home: '/h'), '/h/cal');
    expect(expandHomeAndEnv(r'$HOME/cal', home: '/h'), '/h/cal');
    expect(expandHomeAndEnv(r'${HOME}/cal', home: '/h'), '/h/cal');
  });

  test('loadEvents reads ics files from a vdir', () async {
    final root = Directory.systemTemp.createTempSync('evercal_khal');
    addTearDown(() => root.deleteSync(recursive: true));
    final cal = Directory('${root.path}/cals/home')..createSync(recursive: true);
    final year = DateTime.now().year;
    File('${cal.path}/e.ics').writeAsStringSync('BEGIN:VCALENDAR\r\n'
        'BEGIN:VEVENT\r\nUID:k1\r\nSUMMARY:Dentist\r\n'
        'DTSTART:${year}0310T090000\r\nDTEND:${year}0310T100000\r\n'
        'END:VEVENT\r\nEND:VCALENDAR\r\n');
    final cfgDir = Directory('${root.path}/config/khal')
      ..createSync(recursive: true);
    File('${cfgDir.path}/config').writeAsStringSync(
        '[calendars]\n[[home]]\npath = ${root.path}/cals/*\n');

    final khal = KhalService(
        home: root.path, env: {'XDG_CONFIG_HOME': '${root.path}/config'});
    final events = await khal.loadEvents();
    expect(events[DateTime(year, 3, 10)]!.single.title, 'Dentist');
  });
}
