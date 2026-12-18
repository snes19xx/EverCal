/// khal.dart
///
/// Finds khal's config and reads events straight from its vdir calendars.

import 'dart:io';

import '../models.dart';
import 'ics.dart';

class KhalService {
  final String home;
  final Map<String, String> env;

  KhalService({required this.home, required this.env});

  String _xdgConfigHome() {
    final xdg = env['XDG_CONFIG_HOME'];
    if (xdg != null && xdg.trim().isNotEmpty) return xdg.trim();
    return '$home/.config';
  }

  Future<File?> findConfig() async {
    final cfgHome = _xdgConfigHome();
    final candidates = [
      '$cfgHome/khal/config',
      '$cfgHome/khal/config.ini',
      '$home/.khal/khal.conf',
    ];

    for (final p in candidates) {
      final f = File(p);
      if (await f.exists()) return f;
    }
    return null;
  }

  Future<bool> verify() async {
    try {
      final version = await Process.run('khal', ['--version']);
      if (version.exitCode != 0) return false;

      final cfgFile = await findConfig();
      if (cfgFile == null) return false;

      final raw = await cfgFile.readAsLines();
      final paths = extractCalendarPaths(raw, home: home);
      if (paths.isEmpty) return false;

      final expanded = <String>[];
      for (final p in paths) {
        expanded.addAll(await expandCalendarPathPattern(p));
      }

      for (final p in expanded) {
        if (await Directory(p).exists()) return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<Map<DateTime, List<CalendarEvent>>> loadEvents() async {
    final events = <DateTime, List<CalendarEvent>>{};
    try {
      final cfgFile = await findConfig();
      if (cfgFile == null) return events;

      final raw = await cfgFile.readAsLines();
      final paths = extractCalendarPaths(raw, home: home);

      final expanded = <String>[];
      for (final p in paths) {
        expanded.addAll(await expandCalendarPathPattern(p));
      }

      final now = DateTime.now();
      final minViewable = DateTime(now.year - 1, 1, 1);
      final maxDate = DateTime(now.year + 2, 12, 31);

      for (final calPath in expanded) {
        final dir = Directory(calPath);
        if (!await dir.exists()) continue;

        final ents = await dir
            .list(recursive: false, followLinks: false)
            .toList();
        // Filter valid files first
        final validFiles = ents.whereType<File>().where(
          (e) => e.path.toLowerCase().endsWith('.ics'),
        );

        // Parallel read for contents
        final contents = await Future.wait(
          validFiles.map((f) => f.readAsString()),
        );

        // Parse in memory
        for (String content in contents) {
          try {
            final parsed = parseIcs(
              content,
              source: EventSource.khal,
              sourceId: 'khal',
              minViewable: minViewable,
              maxDate: maxDate,
            );
            parsed.forEach((date, list) {
              events.putIfAbsent(date, () => []);
              events[date]!.addAll(list);
            });
          } catch (_) {}
        }
      }
      for (final date in events.keys) {
        events[date]!.sort((a, b) => a.startTime.compareTo(b.startTime));
      }
    } catch (_) {}
    return events;
  }
}

List<String> extractCalendarPaths(List<String> lines, {required String home}) {
  final out = <String>[];
  for (var line in lines) {
    line = line.trim();
    if (line.isEmpty || line.startsWith('#') || line.startsWith(';')) continue;

    final m = RegExp(
      r'^\s*path\s*=\s*(.+)$',
      caseSensitive: false,
    ).firstMatch(line);
    if (m != null) {
      var val = m.group(1)!.trim();
      if ((val.startsWith('"') && val.endsWith('"')) ||
          (val.startsWith("'") && val.endsWith("'"))) {
        val = val.substring(1, val.length - 1);
      }
      val = expandHomeAndEnv(val, home: home);
      out.add(val);
    }
  }
  return out;
}

String expandHomeAndEnv(String path, {required String home}) {
  var p = path.trim();
  if (p.startsWith('~')) {
    p = home + p.substring(1);
  }
  // I replace the braced form first so its leading $ doesn't get left behind.
  p = p.replaceAll('\${HOME}', home);
  p = p.replaceAll('\$HOME', home);
  p = p.replaceAll('{HOME}', home);
  return p;
}

Future<List<String>> expandCalendarPathPattern(String pathPattern) async {
  if (!pathPattern.contains('*') && !pathPattern.contains('?')) {
    return [pathPattern];
  }

  final sep = Platform.pathSeparator;
  final wildcardIndex = pathPattern.indexOf(RegExp(r'[\*\?]'));
  final lastSepBeforeWildcard = pathPattern.lastIndexOf(sep, wildcardIndex);
  if (lastSepBeforeWildcard == -1) return [];

  final parent = pathPattern.substring(0, lastSepBeforeWildcard);
  final patternSegment = pathPattern.substring(lastSepBeforeWildcard + 1);

  final parentDir = Directory(parent);
  if (!await parentDir.exists()) return [];

  final escaped = RegExp.escape(
    patternSegment,
  ).replaceAll(r'\*', '.*').replaceAll(r'\?', '.');
  final rx = RegExp('^$escaped\$');

  final matches = <String>[];
  final entries = await parentDir
      .list(recursive: false, followLinks: false)
      .toList();
  for (final ent in entries) {
    final name = ent.uri.pathSegments.where((s) => s.isNotEmpty).last;
    if (rx.hasMatch(name) && ent is Directory) {
      matches.add(ent.path);
    }
  }
  return matches;
}
