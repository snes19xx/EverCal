/// home_screen.dart
///
/// The state behind the window, and what each control does.

import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:async';
import 'package:file_picker/file_picker.dart';

import 'models.dart';
import 'services/events.dart';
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
      try {
        final loc = await findCity(result['city']);
        if (loc == null) {
          _say('City not found');
        } else {
          settings['weather_lat'] = loc.lat;
          settings['weather_lon'] = loc.lon;
          settings['weather_place'] = loc.name;
          needsRefresh = true;
          _say('Location set to ${loc.name}');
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
      _importedEvents = await loadImports(widget.storage.importsDir);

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
    await showJunePage<void>(
      context,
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
    return [for (final f in files) f.uri.pathSegments.last];
  }

  Future<bool> _deleteImport(String name) async {
    try {
      await File('${widget.storage.importsDir.path}/$name').delete();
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

  Future<void> _editEvent(CalendarEvent event) async {
    final edited = await showEventDialog(
      context,
      initialDate: event.startTime,
      editing: event,
    );
    if (edited == null) return;
    for (final day in _manualEvents.values) {
      day.removeWhere((e) => e.id == event.id);
    }
    await _addEvent(edited.startTime, edited);
  }

  Future<void> _addEvent(DateTime date, CalendarEvent added) async {
    final event = withFreshId(_manualEvents, added);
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
        (event.source == EventSource.imported && isRepeat(event.id));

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

    if (event.source == EventSource.manual) {
      deleteManual(_manualEvents, event, result);
      setState(() {
        _events = mergeEventMaps(
          mergeEventMaps(_manualEvents, _importedEvents),
          _khalEvents,
        );
      });
      _saveManualEventsToDisk();
    }
    else if (event.source == EventSource.imported && event.sourceId != null) {
      final file = File('${widget.storage.importsDir.path}/${event.sourceId}');
      try {
        if (!await deleteImported(file, event, result)) return;
        await _loadEvents();
        _say('Imported event(s) deleted');
      } catch (e) {
        _say('Error deleting import: $e');
      }
    }
  }

  Future<void> _saveManualEventsToDisk() async {
    await widget.storage.writeManual(eventsToIcs(_manualEvents));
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
      await importIcs(File(path), picked.name, widget.storage.importsDir);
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
      onToday: _goToday,
      onToggleMode: _toggleViewMode,
      onToggleDay: () => _setDayColumn(!_dayColumnOpen),
      onAdd: _showAddPanel,
      onSettings: _showSettings,
      onEdit: _editEvent,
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

  void _goToday() {
    final now = DateTime.now();
    setState(() {
      _selectedDate = DateTime(now.year, now.month, now.day);
      _focusedMonth = _selectedDate;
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
