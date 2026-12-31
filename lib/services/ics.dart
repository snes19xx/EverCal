/// ics.dart
///
/// ICS parsing, recurrence expansion and serialisation. Pure functions, no I/O.

import 'dart:convert';
import 'dart:math';

import '../june/calendar_math.dart';
import '../models.dart';
import '../utils.dart';

// Stable hash (FNV-1a 32-bit) for deterministic IDs
String fnv1aHex(String input) {
  const int fnvPrime = 16777619;
  const int offsetBasis = 2166136261;
  int hash = offsetBasis;

  final bytes = utf8.encode(input);
  for (final b in bytes) {
    hash ^= b;
    hash = (hash * fnvPrime) & 0xFFFFFFFF;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}


Map<DateTime, List<CalendarEvent>> sortedCopy(
    Map<DateTime, List<CalendarEvent>> src) {
  final out = <DateTime, List<CalendarEvent>>{};
  for (final e in src.entries) {
    final list = List<CalendarEvent>.of(e.value);
    list.sort((x, y) => x.startTime.compareTo(y.startTime));
    out[e.key] = list;
  }
  return out;
}

// The UI sorts events 
Map<DateTime, List<CalendarEvent>> mergeEventMaps(
  Map<DateTime, List<CalendarEvent>> a,
  Map<DateTime, List<CalendarEvent>> b,
) {
  if (a.isEmpty) return b;
  if (b.isEmpty) return a;

  final out = <DateTime, List<CalendarEvent>>{};

  // Add all from A
  for (final e in a.entries) {
    out[e.key] = List.of(e.value);
  }

  // Add from B, checking for duplicates
  for (final e in b.entries) {
    if (!out.containsKey(e.key)) {
      out[e.key] = List.of(e.value);
    } else {
      final existingList = out[e.key]!;
      // Create a set of existing IDs for fast lookup
      final existingIds = existingList.map((evt) => evt.id).toSet();
      
      for (final newEvent in e.value) {
        // Only add if ID doesn't exist in the list
        if (!existingIds.contains(newEvent.id)) {
          existingList.add(newEvent);
          existingIds.add(newEvent.id);
        }
      }
    }
  }
  return out;
}


// RFC 5545 text: backslash, newline, comma and semicolon are escaped.
String escapeText(String s) => s
    .replaceAll('\\', '\\\\')
    .replaceAll(RegExp(r'\r\n?|\n'), '\\n')
    .replaceAll(',', '\\,')
    .replaceAll(';', '\\;');

String unescapeText(String s) => s.replaceAllMapped(
  RegExp(r'\\(.)'),
  (m) => m[1] == 'n' || m[1] == 'N' ? '\n' : m[1]!,
);

// ICS Parsing

List<String> unfoldLines(String content) {
  if (content.isEmpty) return const [];
  final unfolded = <String>[];

  for (final raw in LineSplitter.split(content)) {
    var line = raw.replaceAll('\r', '');
    if (line.isEmpty) continue;

    // RFC 5545: a fold is the line break plus exactly one space or tab.
    if (line.startsWith(' ') || line.startsWith('\t')) {
      if (unfolded.isNotEmpty) unfolded.last += line.substring(1);
    } else {
      unfolded.add(line);
    }
  }
  return [for (final l in unfolded) l.trim()];
}

Map<DateTime, List<CalendarEvent>> parseIcs(
  String content, {
  required EventSource source,
  String? sourceId,
  DateTime? minViewable,
  DateTime? maxDate,
}) {
  final events = <DateTime, List<CalendarEvent>>{};
  final lines = unfoldLines(content);

  String? currentSummary;
  DateTime? currentStart;
  DateTime? currentEnd;
  bool startIsDate = false;
  String? currentLocation;
  String? currentDescription;
  String? currentUid;
  String? rrule;
  
  List<DateTime> currentExDates = []; //
  bool inEvent = false;

  // Deterministic disambiguation
  final sigCounts = <String, int>{};

  final now = DateTime.now();
  final localMin = minViewable ?? DateTime(now.year - 1, 1, 1);
  final localMax = maxDate ?? DateTime(now.year + 2, 12, 31);

  for (var line in lines) {
    if (line == 'BEGIN:VEVENT') {
      inEvent = true;
      currentSummary = null;
      currentStart = null;
      currentEnd = null;
      currentLocation = null;
      currentDescription = null;
      currentUid = null;
      rrule = null;
      
      // RESET IT FOR EVERY NEW EVENT
      currentExDates = []; 
      
    } else if (line == 'END:VEVENT' && inEvent) {
      if (currentSummary != null && currentStart != null) {
        // RFC 5545: a date with no end lasts that day.
        final s = currentStart!;
        final endTime = currentEnd ??
            (startIsDate
                ? DateTime(s.year, s.month, s.day + 1)
                : s.add(const Duration(hours: 1)));

        final signature =
            '${sourceId ?? source.name}|${currentUid ?? ""}|${currentSummary!}|${currentStart!.toIso8601String()}|${endTime.toIso8601String()}|${currentLocation ?? ""}|${currentDescription ?? ""}';
        final baseHash = fnv1aHex(signature);

        final seen = (sigCounts[baseHash] ?? 0) + 1;
        sigCounts[baseHash] = seen;

        final baseId = '${source.name}_${sourceId ?? "na"}_${baseHash}_$seen';

        // Check if the Master Event itself is an exception
        bool isMasterExcluded = currentExDates.any((ex) =>
            ex.year == currentStart!.year &&
            ex.month == currentStart!.month &&
            ex.day == currentStart!.day); 

        final baseEvent = CalendarEvent(
          id: baseId,
          title: currentSummary!,
          startTime: currentStart!,
          endTime: endTime,
          location: currentLocation,
          description: currentDescription,
          source: source,
          sourceId: sourceId,
          rrule: rrule,
          isGenerated: false,
          exceptionDates: currentExDates,
          isHidden: isMasterExcluded, // MARK HIDDEN IF EXCLUDED
        );

        // The manual file is rewritten from memory, so nothing in it may be
        // skipped, however old.
        if (source == EventSource.manual ||
            !baseEvent.startTime.isBefore(localMin) &&
                !baseEvent.startTime.isAfter(localMax)) {
          addEventToMap(events, currentStart!, baseEvent);
        }

        if (rrule != null) {
          generateRecurrences(
              events, baseEvent, rrule!, localMin, localMax);
        }
      }
      inEvent = false;
    } else if (inEvent) {
      final colonIndex = line.indexOf(':');
      if (colonIndex != -1) {
        final keyPart = line.substring(0, colonIndex).toUpperCase();
        final value = line.substring(colonIndex + 1);

        if (keyPart.startsWith('SUMMARY'))
          currentSummary = unescapeText(value);
        else if (keyPart.startsWith('DTSTART')) {
          currentStart = parseStrictDate(value);
          startIsDate = !value.contains('T');
        } else if (keyPart.startsWith('DTEND'))
          currentEnd = parseStrictDate(value);
        else if (keyPart.startsWith('LOCATION'))
          currentLocation = unescapeText(value);
        else if (keyPart.startsWith('DESCRIPTION')) {
          currentDescription = unescapeText(value);
        } else if (keyPart.startsWith('UID')) {
          currentUid = value;
        } else if (keyPart.startsWith('RRULE')) {
          final val = value.trim();
          if (val.isNotEmpty) rrule = val;
        }
        
        // PARSE THE EXDATE LINE
        else if (keyPart.startsWith('EXDATE')) { 
           // If keyPart has parameters (like ;TZID=...), value is just the date.
           final datePart = value.trim();
           final dt = parseStrictDate(datePart);
           if (dt != null) currentExDates.add(dt);
        }
      }
    }
  }
  return events;
}

void addEventToMap(Map<DateTime, List<CalendarEvent>> events, DateTime start,
    CalendarEvent event) {
  final date = DateTime(start.year, start.month, start.day);
  events.putIfAbsent(date, () => []).add(event);
}

DateTime? parseStrictDate(String value) {
  try {
    String dateStr = value.trim();
    bool isUtc = dateStr.endsWith('Z');
    if (isUtc) dateStr = dateStr.substring(0, dateStr.length - 1);

    if (dateStr.contains('T')) {
      final parts = dateStr.split('T');
      final d = parts[0];
      final t = parts[1];
      if (d.length == 8 && t.length >= 4) {
        final year = int.parse(d.substring(0, 4));
        final month = int.parse(d.substring(4, 6));
        final day = int.parse(d.substring(6, 8));
        final hour = int.parse(t.substring(0, 2));
        final minute = int.parse(t.substring(2, 4));
        if (isUtc)
          return DateTime.utc(year, month, day, hour, minute).toLocal();
        return DateTime(year, month, day, hour, minute);
      }
    }

    if (dateStr.length == 8) {
      return DateTime(
        int.parse(dateStr.substring(0, 4)),
        int.parse(dateStr.substring(4, 6)),
        int.parse(dateStr.substring(6, 8)),
      );
    }
  } catch (_) {
    return null;
  }
  return null;
}

int weekdayIndex(String day) {
  switch (day.toUpperCase()) {
    case 'MO': return DateTime.monday;
    case 'TU': return DateTime.tuesday;
    case 'WE': return DateTime.wednesday;
    case 'TH': return DateTime.thursday;
    case 'FR': return DateTime.friday;
    case 'SA': return DateTime.saturday;
    case 'SU': return DateTime.sunday;
    default: return DateTime.monday;
  }
}

// Recurrences
void generateRecurrences(
  Map<DateTime, List<CalendarEvent>> events,
  CalendarEvent original,
  String rrule,
  DateTime minViewable,
  DateTime maxDate,
) {
  // Parse RRULE
  final parts = rrule.split(';');
  final map = <String, String>{};
  for (final p in parts) {
    final idx = p.indexOf('=');
    if (idx <= 0) continue;
    map[p.substring(0, idx).toUpperCase().trim()] =
        p.substring(idx + 1).trim();
  }

  final freq = (map['FREQ'] ?? '').toUpperCase();
  final interval = max(1, int.tryParse(map['INTERVAL'] ?? '1') ?? 1);
  final countLimit = int.tryParse(map['COUNT'] ?? '');
  DateTime? until;
  if (map.containsKey('UNTIL')) {
    until = parseStrictDate(map['UNTIL']!);
  }

  // Parse BYDAY (e.g. "MO,WE,FR" or "1FR")
  final List<String> byDayParts =
      map.containsKey('BYDAY') ? map['BYDAY']!.split(',') : [];

  // Cap instances hard limit
  const int maxInstances = 4000;

  // Setup Cursor
  DateTime cursor = original.startTime;
  final first = original.startTime;
  // Wall clock dates, so a clock change can't move a repeat by an hour.
  DateTime at(int year, int month, int day) =>
      DateTime(year, month, day, first.hour, first.minute);
  DateTime wall(DateTime t) =>
      DateTime.utc(t.year, t.month, t.day, t.hour, t.minute);
  final minutes = wall(original.endTime).difference(wall(first)).inMinutes;

  int generatedCount = 0;
  int shown = 0;
  int safetyLoop = 0;

  // **Need to improve**
  while (shown < maxInstances && safetyLoop < 20000) {
    safetyLoop++;

    // Stop if cursor goes beyond max limits
    if (cursor.isAfter(maxDate)) break;

    // Generate Candidates for this Interval
    List<DateTime> candidates = [];

    if (freq == 'WEEKLY' && byDayParts.isNotEmpty) {
      // Find the Monday of this week, then add offsets
      final int currentWeekday = cursor.weekday;
      final DateTime monday =
          at(cursor.year, cursor.month, cursor.day - currentWeekday + 1);

      for (final part in byDayParts) {
        final wdIndex = weekdayIndex(part);
        candidates.add(at(monday.year, monday.month, monday.day + wdIndex - 1));
      }
    } else if (freq == 'MONTHLY' && byDayParts.isNotEmpty) {
      // Expand Nth Weekday (e.g. 1FR, -1MO)
      for (final part in byDayParts) {
        final RegExp reg = RegExp(r'^([-\d]+)?([A-Z]{2})$');
        final match = reg.firstMatch(part);
        if (match != null) {
          final posStr = match.group(1);
          final dayStr = match.group(2)!;
          final targetWd = weekdayIndex(dayStr);

          if (posStr != null) {
            // Nth occurrence
            final int pos = int.parse(posStr);
            List<DateTime> monthDays = [];
            DateTime d = DateTime(cursor.year, cursor.month, 1,
                original.startTime.hour, original.startTime.minute);
            while (d.month == cursor.month) {
              if (d.weekday == targetWd) monthDays.add(d);
              d = at(d.year, d.month, d.day + 1);
            }

            if (pos > 0) {
              if (pos <= monthDays.length) candidates.add(monthDays[pos - 1]);
            } else if (pos < 0) {
              if (monthDays.length + pos >= 0)
                candidates.add(monthDays[monthDays.length + pos]);
            }
          } else {
            // No position -> implied "Every X"
            DateTime d = DateTime(cursor.year, cursor.month, 1,
                original.startTime.hour, original.startTime.minute);
            while (d.month == cursor.month) {
              if (d.weekday == targetWd) candidates.add(d);
              d = at(d.year, d.month, d.day + 1);
            }
          }
        }
      }
    } else {
      // Default: Just the cursor itself
      candidates.add(cursor);
    }

    // Validate and Add Candidates
    candidates.sort();

    for (final start in candidates) {
      if (until != null && start.isAfter(until)) return;
      if (countLimit != null && generatedCount >= countLimit) return;
      if (start.isBefore(original.startTime)) continue;

      bool isExcluded = original.exceptionDates.any((ex) =>
          ex.year == start.year &&
          ex.month == start.month &&
          ex.day == start.day);

      generatedCount++;

      if (isExcluded) continue;

      if (start.isAfter(minViewable) && start.isBefore(maxDate)) {
        // Skip if it's the exact original instance
        if (start.isAtSameMomentAs(original.startTime)) continue;

        shown++;
        addEventToMap(
          events,
          start,
          CalendarEvent(
            id: '${original.id}_r$generatedCount',
            title: original.title,
            startTime: start,
            endTime: DateTime(start.year, start.month, start.day, start.hour,
                start.minute + minutes),
            location: original.location,
            description: original.description,
            source: original.source,
            sourceId: original.sourceId,
            rrule: original.rrule,
            isGenerated: true,
          ),
        );
      }
    }

    // Advance Cursor
    if (freq == 'DAILY') {
      cursor = at(cursor.year, cursor.month, cursor.day + interval);
    } else if (freq == 'WEEKLY') {
      cursor = at(cursor.year, cursor.month, cursor.day + 7 * interval);
    } else if (freq == 'MONTHLY') {
      int newMonth = cursor.month + interval;
      int newYear = cursor.year + ((newMonth - 1) ~/ 12);
      newMonth = ((newMonth - 1) % 12) + 1;
      int newDay = first.day;
      final daysInNewMonth = DateTime(newYear, newMonth + 1, 0).day;
      if (newDay > daysInNewMonth) newDay = daysInNewMonth;
      cursor = at(newYear, newMonth, newDay);
    } else if (freq == 'YEARLY') {
      cursor = at(cursor.year + interval, first.month, first.day);
    } else {
      break;
    }
  }
}


String eventsToIcs(Map<DateTime, List<CalendarEvent>> manualEvents) {
  final buffer = StringBuffer();
  buffer.writeln('BEGIN:VCALENDAR\nVERSION:2.0\nPRODID:-//EverCal Manual//EN');

  final processedIds = <String>{};

  manualEvents.forEach((date, events) {
    for (var event in events) {
      if (event.source != EventSource.manual) continue;
      if (event.isGenerated) continue; // SKIP generated instances
      if (processedIds.contains(event.id)) continue;

      processedIds.add(event.id);

      buffer.writeln('BEGIN:VEVENT');
      buffer.writeln('UID:${event.id}'); // Save stable ID
      buffer.writeln('SUMMARY:${escapeText(event.title)}');
      final allDay = isAllDay(event);
      String stamp(DateTime t) => allDay
          ? ';VALUE=DATE:${fmtIcsDate.format(t)}'
          : ':${fmtIcsTime.format(t)}';
      buffer.writeln('DTSTART${stamp(event.startTime)}');
      buffer.writeln('DTEND${stamp(event.endTime)}');
      if (event.location != null)
        buffer.writeln('LOCATION:${escapeText(event.location!)}');
      if (event.description != null)
        buffer.writeln('DESCRIPTION:${escapeText(event.description!)}');
      if (event.rrule != null)
        buffer.writeln('RRULE:${event.rrule}'); // Save Rule
        // Exception Dates
      if (event.exceptionDates.isNotEmpty) {
        for (final ex in event.exceptionDates) {
          buffer.writeln('EXDATE${stamp(ex)}');
        }
      }
      buffer.writeln('END:VEVENT');
    }
  });
  buffer.writeln('END:VCALENDAR');
  return buffer.toString();
}
