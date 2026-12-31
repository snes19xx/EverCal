/// events.dart
///
/// Import files on disk, and deleting events from them or from the manual
/// calendar. A delete covers 'one', 'following' or 'all' of a repeating event.

import 'dart:convert';
import 'dart:io';

import 'package:intl/intl.dart';

import '../june/calendar_math.dart';
import '../models.dart';
import '../utils.dart';
import 'ics.dart';

typedef EventMap = Map<DateTime, List<CalendarEvent>>;

// 'man_1a2b_r3' is a repeat of 'man_1a2b'.
// Only the end counts: a file name can hold '_r' too.
final _repeat = RegExp(r'_r\d+$');
bool isRepeat(String id) => _repeat.hasMatch(id);
String masterIdOf(String id) => id.replaceFirst(_repeat, '');

Future<EventMap> loadImports(Directory dir) async {
  var all = <DateTime, List<CalendarEvent>>{};
  if (!await dir.exists()) return all;
  await for (final f in dir.list(followLinks: false)) {
    if (f is! File || !f.path.toLowerCase().endsWith('.json')) continue;
    // One unreadable file shouldn't hide the others.
    try {
      final name = f.uri.pathSegments.last;
      final loaded = <DateTime, List<CalendarEvent>>{};
      for (final item in json.decode(await f.readAsString()) as List) {
        if (item is! Map<String, dynamic>) continue;
        var e = CalendarEvent.fromJson(item, name);
        if (e.id.isEmpty) {
          final sig =
              '$name|${e.title}|${e.startTime.toIso8601String()}|${e.endTime.toIso8601String()}|${e.location ?? ""}|${e.description ?? ""}';
          e = e.copyWith(id: 'imp_${fnv1aHex(sig)}');
        }
        final s = e.startTime;
        loaded.putIfAbsent(DateTime(s.year, s.month, s.day), () => []).add(e);
      }
      all = mergeEventMaps(all, loaded);
    } catch (_) {}
  }
  return all;
}

// Writes the events of an .ics file to a dated JSON file in the imports folder.
Future<void> importIcs(File source, String name, Directory importsDir) async {
  final originalName = (name.isEmpty ? 'import.ics' : name)
      .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
      .trim();
  final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());

  final destName = originalName.toLowerCase().endsWith('.ics')
      ? '${originalName.substring(0, originalName.length - 4)}_$stamp.json'
      : '${originalName}_$stamp.json';
  final destPath = '${importsDir.path}/$destName';

  final content = await source.readAsString();

  final now = DateTime.now();
  final minView = DateTime(now.year - 5, 1, 1);
  final maxView = DateTime(now.year + 5, 12, 31);

  final parsedMap = parseIcs(
    content,
    source: EventSource.imported,
    sourceId: destName,
    minViewable: minView,
    maxDate: maxView,
  );

  final flatList = parsedMap.values.expand((x) => x).toList();
  final jsonStr = json.encode(flatList.map((e) => e.toJson()).toList());

  await File(destPath).writeAsString(jsonStr);
}

// Returns whether anything was deleted.
Future<bool> deleteImported(
  File file,
  CalendarEvent event,
  String scope,
) async {
  if (!await file.exists()) return false;
  final masterId = masterIdOf(event.id);
  final List<dynamic> jsonList = json.decode(await file.readAsString());
  final keptList = <dynamic>[];
  var listChanged = false;

  for (final item in jsonList) {
    if (item is! Map<String, dynamic>) continue;

    final String itemId = item['id'] ?? '';
    final bool isTargetGroup =
        (itemId == masterId || itemId.startsWith('${masterId}_r'));

    bool shouldDelete = false;

    if (isTargetGroup) {
      if (scope == 'all') {
        shouldDelete = true;
      } else if (scope == 'following') {
        final DateTime itemStart = DateTime.parse(item['startTime']);
        if (itemStart.isAtSameMomentAs(event.startTime) ||
            itemStart.isAfter(event.startTime)) {
          shouldDelete = true;
        }
      } else {
        if (itemId == event.id) {
          shouldDelete = true;
        }
      }
    }

    if (shouldDelete) {
      listChanged = true;
    } else {
      keptList.add(item);
    }
  }

  if (listChanged) await file.writeAsString(json.encode(keptList));
  return listChanged;
}

// Imports and khal aren't ours to write, and an edit to a repeating event
// would have to ask which of them it means.
bool canEdit(CalendarEvent e) =>
    e.source == EventSource.manual &&
    !e.isGenerated &&
    (e.rrule == null || e.rrule!.isEmpty);

// Ids come from the title and times, so two events can end up with the same
// one, and only one of those would be saved.
CalendarEvent withFreshId(EventMap manual, CalendarEvent event) {
  final taken = {for (final day in manual.values) ...day.map((e) => e.id)};
  var id = event.id;
  for (var n = 2; taken.contains(id); n++) {
    id = '${event.id}_$n';
  }
  return event.copyWith(id: id);
}

void deleteManual(EventMap manual, CalendarEvent event, String scope) {
  final masterId = masterIdOf(event.id);

  CalendarEvent? masterEvent;
  for (var list in manual.values) {
    try {
      masterEvent = list.firstWhere((e) => e.id == masterId && !e.isGenerated);
      break;
    } catch (_) {}
  }

  if (masterEvent != null) {
    if (scope == 'one') {
      final newExceptions = List<DateTime>.from(masterEvent.exceptionDates);
      newExceptions.add(event.startTime);

      bool masterNowHidden = newExceptions.any(
        (ex) =>
            ex.year == masterEvent!.startTime.year &&
            ex.month == masterEvent.startTime.month &&
            ex.day == masterEvent.startTime.day,
      );

      final updatedMaster = masterEvent.copyWith(
        exceptionDates: newExceptions,
        isHidden: masterNowHidden,
      );
      _replaceMaster(manual, masterEvent, updatedMaster);
    } else if (scope == 'following') {
      final cutOffDate = event.startTime.subtract(const Duration(seconds: 1));
      // RFC 5545 wants the same kind of value as DTSTART.
      final untillStr = (isAllDay(masterEvent) ? fmtIcsDate : fmtIcsTime)
          .format(cutOffDate);

      String newRrule = masterEvent.rrule ?? "";
      if (newRrule.contains('UNTIL=')) {
        newRrule = newRrule.replaceAll(
          RegExp(r'UNTIL=[^;]+'),
          'UNTIL=$untillStr',
        );
      } else {
        newRrule += ';UNTIL=$untillStr';
      }
      if (newRrule.contains('COUNT=')) {
        newRrule = newRrule.replaceAll(RegExp(r';?COUNT=[^;]+'), '');
      }

      final updatedMaster = CalendarEvent(
        id: masterEvent.id,
        title: masterEvent.title,
        startTime: masterEvent.startTime,
        endTime: masterEvent.endTime,
        location: masterEvent.location,
        description: masterEvent.description,
        source: masterEvent.source,
        sourceId: masterEvent.sourceId,
        rrule: newRrule,
        isGenerated: false,
        exceptionDates: masterEvent.exceptionDates,
      );
      _replaceMaster(manual, masterEvent, updatedMaster);
    } else if (scope == 'all') {
      manual.forEach((_, list) {
        list.removeWhere(
          (e) => e.id == masterId || e.id.startsWith('${masterId}_r'),
        );
      });
    }
  }
}

void _replaceMaster(
  EventMap manual,
  CalendarEvent oldMaster,
  CalendarEvent newMaster,
) {
  final masterDate = DateTime(
    oldMaster.startTime.year,
    oldMaster.startTime.month,
    oldMaster.startTime.day,
  );

  if (manual[masterDate] != null) {
    final index = manual[masterDate]!.indexWhere((e) => e.id == oldMaster.id);
    if (index != -1) {
      manual[masterDate]![index] = newMaster;
    }
  }

  manual.forEach((d, list) {
    list.removeWhere((e) => e.id.startsWith('${oldMaster.id}_r'));
  });

  final now = DateTime.now();
  if (newMaster.rrule != null) {
    generateRecurrences(
      manual,
      newMaster,
      newMaster.rrule!,
      DateTime(now.year - 1),
      DateTime(now.year + 2),
    );
  }
}
