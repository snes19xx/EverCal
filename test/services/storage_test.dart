import 'dart:convert';
import 'dart:io';

import 'package:ever_cal/services/storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory base;
  late Storage storage;

  setUp(() {
    base = Directory.systemTemp.createTempSync('evercal_storage');
    storage = Storage(base);
  });

  tearDown(() => base.deleteSync(recursive: true));

  test('updateSettings keeps other keys', () async {
    storage.settingsFile.writeAsStringSync(json.encode({
      'theme_mode': 'light',
      'plates': {'1': 'fern.jpg'},
      'weather_unit': 'kelvin',
    }));

    await storage.updateSettings({'khalEnabled': false});

    final s = json.decode(storage.settingsFile.readAsStringSync());
    expect(s['theme_mode'], 'light');
    expect(s['plates']['1'], 'fern.jpg');
    expect(s['weather_unit'], 'kelvin');
    expect(s['khalEnabled'], false);
  });

  test('readSettings on corrupt file returns empty', () async {
    storage.settingsFile.writeAsStringSync('{not json');
    expect(await storage.readSettings(), isEmpty);
  });

  test('updateSettings null removes key', () async {
    storage.settingsFile
        .writeAsStringSync(json.encode({'a': 1, 'weather_lat': 43.6}));
    await storage.updateSettings({'weather_lat': null});
    expect(await storage.readSettings(), {'a': 1});
  });

  test('ensureDirs creates manual, imports and plates', () async {
    await storage.ensureDirs();
    expect(storage.manualDir.existsSync(), isTrue);
    expect(storage.importsDir.existsSync(), isTrue);
    expect(storage.platesDir.existsSync(), isTrue);
  });
}
