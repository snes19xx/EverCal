/// storage.dart
///
/// Where EverCal keeps its files, and the one place settings.json is written.

import 'dart:convert';
import 'dart:io';

class Storage {
  final Directory baseDir;

  Storage(this.baseDir);

  factory Storage.forHome() {
    final home = Platform.environment['HOME'] ?? '';
    return Storage(Directory('$home/Documents/EverCal'));
  }

  Directory get manualDir => Directory('${baseDir.path}/manual');
  Directory get importsDir => Directory('${baseDir.path}/imports');
  Directory get platesDir => Directory('${baseDir.path}/plates');
  File get manualFile => File('${manualDir.path}/manual.ics');
  File get settingsFile => File('${baseDir.path}/settings.json');

  Future<void> ensureDirs() async {
    for (final d in [manualDir, importsDir, platesDir]) {
      if (!await d.exists()) await d.create(recursive: true);
    }
  }

  Future<Map<String, dynamic>> readSettings() async {
    try {
      if (!await settingsFile.exists()) return {};
      final decoded = json.decode(await settingsFile.readAsString());
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return {};
  }

  Future<void> _last = Future.value();

  // One write at a time, or two callers could each drop the other's change.
  Future<void> _queue(Future<void> Function() job) =>
      _last = _last.then((_) => job());

  // Rename swaps the whole file at once, so nobody reads half of it.
  Future<void> _replace(File file, String text) async {
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(text, flush: true);
    await tmp.rename(file.path);
  }

  // I always merge into what is on disk, so no caller can drop keys it
  // doesn't know about. A null value removes the key.
  Future<void> updateSettings(Map<String, dynamic> changes) => _queue(() async {
    try {
      final settings = await readSettings();
      if (settings.isEmpty && await settingsFile.exists()) {
        final old = await settingsFile.readAsString();
        if (old.trim() != '{}') {
          await File('${settingsFile.path}.bad').writeAsString(old);
        }
      }
      changes.forEach(
        (k, v) => v == null ? settings.remove(k) : settings[k] = v,
      );
      await _replace(settingsFile, json.encode(settings));
    } catch (_) {}
  });

  Future<void> writeManual(String ics) => _queue(() async {
    try {
      await _replace(manualFile, ics);
    } catch (_) {}
  });
}
