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

  // I always merge into what is on disk, so no caller can drop keys it
  // doesn't know about. A null value removes the key.
  Future<void> updateSettings(Map<String, dynamic> changes) async {
    final settings = await readSettings();
    changes.forEach((k, v) => v == null ? settings.remove(k) : settings[k] = v);
    try {
      if (!await baseDir.exists()) await baseDir.create(recursive: true);
      await settingsFile.writeAsString(json.encode(settings));
    } catch (_) {}
  }
}
