/// main.dart
///
/// The entry point of the application.
/// Configures the MaterialApp, Themes, and the FileWatcher for auto-theme.
/// Binds the Home Screen.

import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:async';
import 'models.dart';
import 'home_screen.dart';
import 'june/theme.dart';
import 'june/tokens.dart';
import 'services/storage.dart';

void main() {
  runApp(const MyCalendarApp());
}

class MyCalendarApp extends StatefulWidget {
  const MyCalendarApp({super.key});

  @override
  State<MyCalendarApp> createState() => _MyCalendarAppState();
}

class _MyCalendarAppState extends State<MyCalendarApp> {
  AppThemeSetting _themeSetting = AppThemeSetting.auto; //Default setting
  ThemeMode _effectiveThemeMode = ThemeMode.dark; // Default theme
  StreamSubscription<FileSystemEvent>? _themeFileSubscription;
  WeatherUnit _weatherUnit = WeatherUnit.celsius; // Default weather unit
  final Storage _storage = Storage.forHome();

  String get _stateFilePath {
    final home = Platform.environment['HOME'] ?? '';
    return '$home/.cache/quickshell/theme_mode';
  }

  @override
  void initState() {
    super.initState();
    _initThemeOnBoot();
  }

  @override
  void dispose() {
    _stopWatchingTheme();
    super.dispose();
  }

  // Theme states are persistent
  Future<void> _initThemeOnBoot() async {
    
    // Check JSON settings first
    final settings = await _storage.readSettings();
    final mode = settings['theme_mode'] ?? 'auto';
    final savedUnit = settings['weather_unit'];
    if (savedUnit == 'fahrenheit')
      _weatherUnit = WeatherUnit.fahrenheit;
    else if (savedUnit == 'kelvin')
      _weatherUnit = WeatherUnit.kelvin;
    else
      _weatherUnit = WeatherUnit.celsius;

    // Load View Mode
    final savedView = settings['calendar_view'];
    
    if (mode == 'light') {
      setState(() => _themeSetting = AppThemeSetting.light);
      _updateManualTheme(ThemeMode.light);
    } else if (mode == 'dark') {
      setState(() => _themeSetting = AppThemeSetting.dark);
      _updateManualTheme(ThemeMode.dark);
    } else {
      // if 'auto'-- defer to the file watcher
      setState(() => _themeSetting = AppThemeSetting.auto);
      _startWatchingTheme();
    }
  }

  Future<void> _setScheme(AppThemeSetting scheme) async {
    setState(() => _themeSetting = scheme);
    switch (scheme) {
      case AppThemeSetting.dark:
        _updateManualTheme(ThemeMode.dark);
      case AppThemeSetting.light:
        _updateManualTheme(ThemeMode.light);
      case AppThemeSetting.auto:
        _startWatchingTheme();
    }
    await _storage.updateSettings({'theme_mode': scheme.name});
  }

// Manual theme Mode
  void _updateManualTheme(ThemeMode mode) {
    _stopWatchingTheme();
    setState(() {
      _effectiveThemeMode = mode;
    });
  }
// Auto Mode (from File Watcher)
  void _startWatchingTheme() {
    _readStateFile(); // Read immediately
// Watch for changes
    final file = File(_stateFilePath);
    _themeFileSubscription?.cancel();

    // if state file doesn't exist, fall back to dark (and don't watch)
    try {
      if (!file.existsSync()) {
        if (mounted) setState(() => _effectiveThemeMode = ThemeMode.dark);
        return;
      }
      _themeFileSubscription =
          file.watch(events: FileSystemEvent.modify).listen((event) async {
        await Future.delayed(const Duration(milliseconds: 50));
        if (mounted) _readStateFile();
      });
    } catch (_) {
      if (mounted) setState(() => _effectiveThemeMode = ThemeMode.dark);
    }
  }

  void _stopWatchingTheme() {
    _themeFileSubscription?.cancel();
    _themeFileSubscription = null;
  }

  Future<void> _readStateFile() async {
    try {
      final file = File(_stateFilePath);
    
    // Missing file = dark
      if (!await file.exists()) {
        setState(() => _effectiveThemeMode = ThemeMode.dark);
        return;
      }
      final content = await file.readAsString();
      final trimmed = content.trim().toLowerCase();
      setState(() {
        if (trimmed == 'light') {
          _effectiveThemeMode = ThemeMode.light;
        } else {
          // Default to dark for 'dark' or any error
          _effectiveThemeMode = ThemeMode.dark;
        }
      });
    } catch (_) {
      // Fail to dark if permissions/path error
      setState(() => _effectiveThemeMode = ThemeMode.dark);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EverCal',
      debugShowCheckedModeBanner: false,
      theme: juneTheme(Brightness.light),
      darkTheme: juneTheme(Brightness.dark),
      themeAnimationDuration: const Duration(milliseconds: 600),
      themeAnimationCurve: juneCalm,
      themeMode: _effectiveThemeMode, // Mode from above
      home: CalendarHome(
        storage: _storage,
        scheme: _themeSetting,
        onScheme: _setScheme,
      ),
    );
  }
}