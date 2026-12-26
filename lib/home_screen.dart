/// home_screen.dart
///
/// Contains the main Stateful implementation of the Calendar:
/// file I/O, parsing (ICS/JSON/Khal), recurrence generation,
/// weather fetching, and layout management.

import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart'; // For LineSplitter

import 'models.dart';
import 'services/ics.dart';
import 'services/khal.dart';
import 'june/add_panel.dart';
import 'june/event_dialog.dart';
import 'june/home_layout.dart';
import 'june/location_dialog.dart';
import 'june/overlays.dart';
import 'june/settings_panel.dart';
import 'services/plates.dart';
import 'services/storage.dart';
import 'services/weather.dart';
import 'utils.dart';

class CalendarHome extends StatefulWidget {
  final Storage storage;
  final AppThemeSetting scheme;
  final ValueChanged<AppThemeSetting> onScheme;

  const CalendarHome({
    super.key,
    required this.storage,
    required this.scheme,
    required this.onScheme,
  });

  @override
  State<CalendarHome> createState() => _CalendarHomeState();
}

class _CalendarHomeState extends State<CalendarHome> {
  late DateTime _selectedDate;
  DateTime _focusedMonth = DateTime.now();
  CalendarViewMode _viewMode = CalendarViewMode.month; // Default view (month)

  Map<DateTime, List<CalendarEvent>> _events = {};
  Map<DateTime, List<CalendarEvent>> _manualEvents = {};
  Map<DateTime, List<CalendarEvent>> _importedEvents = {};
  Map<DateTime, List<CalendarEvent>> _khalEvents = {};

  WeatherReport? _weather;
  bool _dayColumnOpen = true;
  late final PlateStore _plates = PlateStore(widget.storage.platesDir);
  List<String> _plateNames = const [];
  Map<String, dynamic>? _plateAssignments;
  bool _isLoading = true;
  String? _errorMessage;
  WeatherUnit _weatherUnit = WeatherUnit.celsius;

  bool _khalConnected = false;
  final KhalService _khal = KhalService(
    home: Platform.environment['HOME'] ?? '',
    env: Platform.environment,
  );
  bool _khalEnabledByUser = false;
  // At Startup (the default scroll position)
  final ScrollController _weekScrollController = ScrollController(
    initialScrollOffset: 520,
  ); // 9 AM = 9 * 60

  // HELPER FUNCTION

  void _updateMasterEvent(CalendarEvent oldMaster, CalendarEvent newMaster) {
    // Find where the master lives in the map
    final masterDate = DateTime(
      oldMaster.startTime.year,
      oldMaster.startTime.month,
      oldMaster.startTime.day,
    );

    if (_manualEvents[masterDate] != null) {
      final index = _manualEvents[masterDate]!.indexWhere(
        (e) => e.id == oldMaster.id,
      );
      if (index != -1) {
        _manualEvents[masterDate]![index] = newMaster;
      }
    }

    // Clear all generated instances of this event from memory
    _manualEvents.forEach((d, list) {
      list.removeWhere((e) => e.id.startsWith('${oldMaster.id}_r'));
    });

    // Regenerate with new rules
    final now = DateTime.now();
    if (newMaster.rrule != null) {
      generateRecurrences(
        _manualEvents,
        newMaster,
        newMaster.rrule!,
        DateTime(now.year - 1),
        DateTime(now.year + 2),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _loadEvents();
    _loadPrefs();
    _loadPlates();
    _loadWeather();
  }

  String _joinPath(List<String> parts) {
    final sep = Platform.pathSeparator;
    return parts.where((p) => p.isNotEmpty).join(sep);
  }

  String _basename(String path) {
    final sep = Platform.pathSeparator;
    final parts = path.split(sep);
    return parts.isEmpty ? path : parts.last;
  }

  String _sanitizeFilename(String name) {
    final bad = RegExp(r'[\\/:*?"<>|]');
    return name.replaceAll(bad, '_').trim();
  }

  // Toggle View Mode
  Future<void> _toggleViewMode() async {
    setState(() {
      _viewMode = _viewMode == CalendarViewMode.month
          ? CalendarViewMode.week
          : CalendarViewMode.month;
    });

    await widget.storage.updateSettings({'calendar_view': _viewMode.name});
  }

  Future<void> _loadPrefs() async {
    final settings = await widget.storage.readSettings();
    if (!mounted) return;
    setState(() {
      _viewMode = settings['calendar_view'] == 'week'
          ? CalendarViewMode.week
          : CalendarViewMode.month;
      _dayColumnOpen = settings['day_column_open'] != false;
      _weatherUnit = WeatherUnit.values.firstWhere(
        (u) => u.name == settings['weather_unit'],
        orElse: () => WeatherUnit.celsius,
      );
    });
  }

  Future<void> _loadWeather() async {
    final settings = await widget.storage.readSettings();
    final (lat, lon) = await resolveLocation(settings);
    final report = await fetchWeather(lat, lon);
    if (mounted && report != null) setState(() => _weather = report);
  }

  Future<void> _showLocationSearch() async {
    final result = await showLocationDialog(context, unit: _weatherUnit);
    if (result == null) return;

    // PROCESS RESULTS
    final settings = <String, dynamic>{};
    bool needsRefresh = false;

    // Save Unit
    if (result['unit'] is WeatherUnit) {
      _weatherUnit = result['unit'];
      settings['weather_unit'] = _weatherUnit.name;
      setState(() {});
    }

    // For Auto-Detect Flag
    if (result['useAuto'] == true) {
      settings['weather_lat'] = null;
      settings['weather_lon'] = null;
      settings['weather_place'] = null;
      needsRefresh = true;
      _say('Using automatic location');
    }
    // City Search
    else if (result['city'] != null && result['city'].toString().isNotEmpty) {
      final cityName = result['city'];
      try {
        final url =
            'https://geocoding-api.open-meteo.com/v1/search?name=$cityName&count=1&format=json';
        final res = await http.get(Uri.parse(url));
        if (res.statusCode == 200) {
          final data = json.decode(res.body);
          if (data['results'] != null && data['results'].isNotEmpty) {
            final loc = data['results'][0];
            settings['weather_lat'] = loc['latitude'];
            settings['weather_lon'] = loc['longitude'];
            settings['weather_place'] = loc['name'];
            needsRefresh = true;
            _say('Location set to ${loc['name']}');
          } else {
            _say('City not found');
          }
        }
      } catch (_) {}
    }

    await widget.storage.updateSettings(settings);
    if (needsRefresh) _loadWeather();
  }

  // Load + merge events
  Future<void> _loadEvents() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await widget.storage.ensureDirs();

      final settings = await widget.storage.readSettings();
      _khalEnabledByUser = settings['khalEnabled'] == true;

      // Manual (ICS)
      _manualEvents = {};
      final mFile = widget.storage.manualFile;
      if (await mFile.exists()) {
        final content = await mFile.readAsString();
        _manualEvents = parseIcs(
          content,
          source: EventSource.manual,
          sourceId: 'manual',
        );
      }

      // Imports (JSON)
      _importedEvents = {};
      final iDir = widget.storage.importsDir;
      if (await iDir.exists()) {
        final files = await iDir
            .list(recursive: false, followLinks: false)
            .toList();
        for (final ent in files) {
          if (ent is! File) continue;
          if (!ent.path.toLowerCase().endsWith('.json')) continue;

          try {
            final content = await ent.readAsString();
            final List<dynamic> rawList = json.decode(content);
            final sourceId = _basename(ent.path);

            final loadedMap = <DateTime, List<CalendarEvent>>{};
            for (final item in rawList) {
              if (item is! Map<String, dynamic>) continue;
              final e = CalendarEvent.fromJson(item, sourceId);
              if (e.id.isEmpty) {
                // If an old JSON file somehow has no ids,
                final sig =
                    '${sourceId}|${e.title}|${e.startTime.toIso8601String()}|${e.endTime.toIso8601String()}|${e.location ?? ""}|${e.description ?? ""}';
                final fixed = CalendarEvent(
                  id: 'imp_${fnv1aHex(sig)}',
                  title: e.title,
                  startTime: e.startTime,
                  endTime: e.endTime,
                  location: e.location,
                  description: e.description,
                  source: e.source,
                  sourceId: e.sourceId,
                );
                final date = DateTime(
                  fixed.startTime.year,
                  fixed.startTime.month,
                  fixed.startTime.day,
                );
                loadedMap.putIfAbsent(date, () => []).add(fixed);
              } else {
                final date = DateTime(
                  e.startTime.year,
                  e.startTime.month,
                  e.startTime.day,
                );
                loadedMap.putIfAbsent(date, () => []).add(e);
              }
            }

            _importedEvents = mergeEventMaps(_importedEvents, loadedMap);
          } catch (_) {}
        }
      }

      // Khal
      _khalEvents = {};
      bool khalConnectedNow = false;
      if (_khalEnabledByUser) {
        khalConnectedNow = await _khal.verify();
        if (khalConnectedNow) {
          _khalEvents = await _khal.loadEvents();
        } else {
          _khalEnabledByUser = false;
          await widget.storage.updateSettings({'khalEnabled': false});
        }
      }
      _khalConnected = khalConnectedNow;

      _events = mergeEventMaps(
        mergeEventMaps(_manualEvents, _importedEvents),
        _khalEvents,
      );

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading calendar: $e';
        _isLoading = false;
      });
    }
  }

  Future<bool> _connectToKhal() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final ok = await _khal.verify();
    if (!ok) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _say("You don't have khal or you haven't set it up.");
      }
      return false;
    }
    _khalEnabledByUser = true;
    await widget.storage.updateSettings({'khalEnabled': true});
    _khalConnected = true;
    _khalEvents = await _khal.loadEvents();
    final merged = mergeEventMaps(
      mergeEventMaps(_manualEvents, _importedEvents),
      _khalEvents,
    );
    if (mounted) {
      setState(() {
        _events = merged;
        _isLoading = false;
      });
      _say('Khal connected');
    }
    return true;
  }

  Future<bool> _refreshKhalConnectionState() async {
    if (!_khalEnabledByUser) return false;
    final ok = await _khal.verify();
    if (!ok) {
      _khalEnabledByUser = false;
      _khalConnected = false;
      _khalEvents = {};
      await widget.storage.updateSettings({'khalEnabled': false});
      final merged = mergeEventMaps(_manualEvents, _importedEvents);
      if (mounted) setState(() => _events = merged);
    }
    return ok;
  }

  void _say(String text) {
    if (mounted) showJuneToast(context, text);
  }

  Future<void> _showAddPanel() async {
    switch (await showAddPanel(context)) {
      case AddChoice.event:
        if (mounted) await _showAddEventDialog();
      case AddChoice.importFile:
        await _importICS();
      case null:
    }
  }

  Future<void> _showSettings() async {
    final imports = await _importNames();
    final place = await _placeName();
    if (!mounted) return;
    await showJuneOverlay<void>(
      context,
      maxWidth: 660,
      builder: (_) => JuneSettingsPanel(
        scheme: widget.scheme,
        onScheme: widget.onScheme,
        unit: _weatherUnit,
        onUnit: _setUnit,
        place: place,
        onChangePlace: () async {
          await _showLocationSearch();
          return (place: await _placeName(), unit: _weatherUnit);
        },
        khalConnected: _khalConnected,
        checkKhal: _refreshKhalConnectionState,
        connectKhal: _connectToKhal,
        imports: imports,
        onDeleteImport: _deleteImport,
        plates: _plates,
        assignments: _plateAssignments ?? const {},
        month: _focusedMonth.month,
        onPlates: _setPlates,
      ),
    );
  }

  Future<String?> _placeName() async {
    final settings = await widget.storage.readSettings();
    if (settings['weather_lat'] is! num) return null;
    final name = settings['weather_place'];
    return name is String ? name : 'Saved place';
  }

  void _setUnit(WeatherUnit unit) {
    setState(() => _weatherUnit = unit);
    widget.storage.updateSettings({'weather_unit': unit.name});
  }

  Future<void> _setPlates(Map<String, dynamic> assignments) async {
    await widget.storage.updateSettings({'plates': assignments});
    await _loadPlates();
  }

  // Newest first.
  Future<List<String>> _importNames() async {
    await widget.storage.ensureDirs();
    final files = await widget.storage.importsDir
        .list(followLinks: false)
        .where((e) => e is File && e.path.toLowerCase().endsWith('.json'))
        .toList();
    files.sort(
      (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
    );
    return [for (final f in files) _basename(f.path)];
  }

  Future<bool> _deleteImport(String name) async {
    try {
      await File(_joinPath([widget.storage.importsDir.path, name])).delete();
    } catch (e) {
      _say('Failed: $e');
      return false;
    }
    _say('Import deleted');
    await _loadEvents();
    return true;
  }

  Future<void> _showAddEventDialog() async {
    final event = await showEventDialog(context, initialDate: _selectedDate);
    if (event != null) await _addEvent(event.startTime, event);
  }

  Future<void> _addEvent(DateTime date, CalendarEvent event) async {
    final normalized = DateTime(date.year, date.month, date.day);

    // Update In-Memory Map Immediately
    if (_manualEvents[normalized] == null) _manualEvents[normalized] = [];
    _manualEvents[normalized]!.add(event);

    // Instant Feedback
    if (event.rrule != null) {
      final now = DateTime.now();
      // Generate repeats for the UI immediately without parsing ICS
      generateRecurrences(
        _manualEvents,
        event,
        event.rrule!,
        DateTime(now.year - 1, 1, 1),
        DateTime(now.year + 2, 12, 31),
      );
    }

    // Update the Main View OPtimistically
    setState(() {
      _events = mergeEventMaps(
        mergeEventMaps(_manualEvents, _importedEvents),
        _khalEvents,
      );
    });

    // Save to disk in background
    _saveManualEventsToDisk();
  }

  bool _sameEvent(CalendarEvent a, CalendarEvent b) => a.id == b.id;

  Future<void> _deleteEvent(DateTime date, CalendarEvent event) async {
    // Khal Events cannot be deleted here (for now)
    if (event.source == EventSource.khal) {
      _say('Khal events cannot be deleted here. Please use khal/vdirsyncer.');
      return;
    }

    // Check if Recurring
    bool isRecurring =
        (event.rrule != null && event.rrule!.isNotEmpty) ||
        event.isGenerated ||
        (event.source == EventSource.imported && event.id.contains('_r'));

    String result = 'all'; // Default for non-recurring

    // Show Dialog ONLY if recurring
    if (isRecurring) {
      final selection = await askRecurringDelete(context);
      if (selection == null) return;
      result = selection;
    } else {
      // If not recurring,
      result = 'one';
    }

    // MANUAL EVENTS
    if (event.source == EventSource.manual) {
      final masterId = event.id.contains('_r')
          ? event.id.split('_r')[0]
          : event.id;

      CalendarEvent? masterEvent;
      for (var list in _manualEvents.values) {
        try {
          masterEvent = list.firstWhere(
            (e) => e.id == masterId && !e.isGenerated,
          );
          break;
        } catch (_) {}
      }

      if (masterEvent != null) {
        if (result == 'one') {
          // A: THIS EVENT ONLY (with Exception)
          final newExceptions = List<DateTime>.from(masterEvent.exceptionDates);
          newExceptions.add(event.startTime);

          // Check if it is hiding the master itself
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
          _updateMasterEvent(masterEvent, updatedMaster);
        } else if (result == 'following') {
          // B: ALL FOLLOWING (Truncate)
          final cutOffDate = event.startTime.subtract(
            const Duration(seconds: 1),
          );
          final untillStr = fmtIcsTime.format(cutOffDate);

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
          _updateMasterEvent(masterEvent, updatedMaster);
        } else if (result == 'all') {
          // C: DELETE ALL
          _manualEvents.forEach((_, list) {
            list.removeWhere(
              (e) => e.id == masterId || e.id.startsWith('${masterId}_r'),
            );
          });
        }
      }

      setState(() {
        _events = mergeEventMaps(
          mergeEventMaps(_manualEvents, _importedEvents),
          _khalEvents,
        );
      });
      _saveManualEventsToDisk();
    }
    // IMPORTED EVENTS
    else if (event.source == EventSource.imported && event.sourceId != null) {
      final file = File(
        _joinPath([widget.storage.importsDir.path, event.sourceId!]),
      );

      // Identify the group ID (strip the _r suffix)
      final masterId = event.id.contains('_r')
          ? event.id.split('_r')[0]
          : event.id;

      if (await file.exists()) {
        try {
          final content = await file.readAsString();
          final List<dynamic> jsonList = json.decode(content);
          final List<dynamic> keptList = [];
          bool listChanged = false;

          for (final item in jsonList) {
            if (item is! Map<String, dynamic>) continue;

            final String itemId = item['id'] ?? '';
            // Determine if this item belongs to the event group
            final bool isTargetGroup =
                (itemId == masterId || itemId.startsWith('${masterId}_r'));

            bool shouldDelete = false;

            if (isTargetGroup) {
              if (result == 'all') {
                shouldDelete = true;
              } else if (result == 'following') {
                // Parse time to compare
                final DateTime itemStart = DateTime.parse(item['startTime']);
                // Delete if it starts on or after the selected instance
                if (itemStart.isAtSameMomentAs(event.startTime) ||
                    itemStart.isAfter(event.startTime)) {
                  shouldDelete = true;
                }
              } else {
                // 'one' - only exact ID match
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

          if (listChanged) {
            await file.writeAsString(json.encode(keptList));
            // Reload events to refresh the UI and Maps completely
            await _loadEvents();

            _say('Imported event(s) deleted');
          }
        } catch (e) {
          _say('Error deleting import: $e');
        }
      }
    }
  }

  Future<void> _saveManualEventsToDisk() async {
    await widget.storage.ensureDirs();
    final file = widget.storage.manualFile;
    final content = eventsToIcs(_manualEvents);
    await file.writeAsString(content);
  }

  // ICS to JSON [IMPORT]
  Future<void> _importICS() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['ics'],
        dialogTitle: 'Import ICS',
      );
      if (result == null) {
        _say('Import cancelled');
        return;
      }
      final picked = result.files.single;
      final path = picked.path;
      if (path == null) return;

      await widget.storage.ensureDirs();
      final originalName = _sanitizeFilename(
        picked.name.isNotEmpty ? picked.name : 'import.ics',
      );
      final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());

      final destName = originalName.toLowerCase().endsWith('.ics')
          ? '${originalName.substring(0, originalName.length - 4)}_$stamp.json'
          : '${originalName}_$stamp.json';
      final destPath = _joinPath([widget.storage.importsDir.path, destName]);

      final content = await File(path).readAsString();

      final now = DateTime.now();
      final minView = DateTime(now.year - 5, 1, 1);
      final maxView = DateTime(now.year + 5, 12, 31);

      final parsedMap = parseIcs(
        content,
        source: EventSource.imported,
        sourceId: destName, // owning file id
        minViewable: minView,
        maxDate: maxView,
      );

      final flatList = parsedMap.values.expand((x) => x).toList();
      final jsonStr = json.encode(flatList.map((e) => e.toJson()).toList());

      await File(destPath).writeAsString(jsonStr);

      await _loadEvents();
      _say('Import successful');
    } catch (e) {
      _say('Import failed: $e');
    }
  }

  // UI

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_isLoading)
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: theme.colorScheme.primary),
        ),
      );
    if (_errorMessage != null)
      return Scaffold(body: Center(child: Text(_errorMessage!)));

    final now = DateTime.now();
    final plateName = resolvePlate(
      _focusedMonth.month,
      _plateAssignments,
      _plateNames,
    );

    return JuneHomeLayout(
      mode: _viewMode,
      month: _focusedMonth,
      selected: _selectedDate,
      today: DateTime(now.year, now.month, now.day),
      events: _events,
      weather: _weather,
      unit: _weatherUnit,
      plate: plateName == null ? null : _plates.fileFor(plateName),
      dayColumnOpen: _dayColumnOpen,
      weekScroll: _weekScrollController,
      onSelect: _selectDay,
      onPrev: () => _step(-1),
      onNext: () => _step(1),
      onToggleMode: _toggleViewMode,
      onToggleDay: () => _setDayColumn(!_dayColumnOpen),
      onAdd: _showAddPanel,
      onSettings: _showSettings,
      onDelete: (e) => _deleteEvent(_selectedDate, e),
    );
  }

  void _step(int dir) {
    setState(() {
      _focusedMonth = _viewMode == CalendarViewMode.month
          ? DateTime(_focusedMonth.year, _focusedMonth.month + dir)
          : DateTime(
              _focusedMonth.year,
              _focusedMonth.month,
              _focusedMonth.day + 7 * dir,
            );
    });
  }

  // Clicking a day while the column is collapsed opens it on that day.
  void _selectDay(DateTime d) {
    setState(() => _selectedDate = d);
    if (!_dayColumnOpen) _setDayColumn(true);
  }

  void _setDayColumn(bool open) {
    setState(() => _dayColumnOpen = open);
    widget.storage.updateSettings({'day_column_open': open});
  }

  Future<void> _loadPlates() async {
    final names = await _plates.list();
    final settings = await widget.storage.readSettings();
    if (!mounted) return;
    setState(() {
      _plateNames = names;
      _plateAssignments = settings['plates'] is Map
          ? Map<String, dynamic>.from(settings['plates'])
          : null;
    });
  }
}
