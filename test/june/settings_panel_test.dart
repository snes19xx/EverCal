import 'dart:io';

import 'package:ever_cal/june/add_panel.dart';
import 'package:ever_cal/june/settings_panel.dart';
import 'package:ever_cal/june/theme.dart';
import 'package:ever_cal/models.dart';
import 'package:ever_cal/services/plates.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<Object?> calls;
  setUp(() => calls = []);

  Future<void> open(
    WidgetTester t, {
    bool khal = false,
    bool khalWorks = true,
    List<String> imports = const [],
    Size size = const Size(700, 900),
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: juneTheme(Brightness.light),
        home: Scaffold(
          body: JuneSettingsPanel(
            scheme: AppThemeSetting.auto,
            onScheme: calls.add,
            unit: WeatherUnit.celsius,
            onUnit: calls.add,
            place: null,
            onChangePlace: () async =>
                (place: 'Vancouver', unit: WeatherUnit.kelvin),
            khalConnected: khal,
            checkKhal: () async => khal && khalWorks,
            connectKhal: () async => khalWorks,
            imports: imports,
            onDeleteImport: (n) async {
              calls.add(n);
              return true;
            },
            plates: PlateStore(Directory('/nope')),
            assignments: const {},
            month: 12,
            onPlates: calls.add,
          ),
        ),
      ),
    );
    await t.pump();
  }

  testWidgets('choosing Light calls the setter with light', (t) async {
    await open(t);
    await t.tap(find.text('Light'));
    expect(calls, [AppThemeSetting.light]);
  });

  testWidgets('choosing a unit calls the setter', (t) async {
    await open(t);
    await t.tap(find.text('Fahrenheit'));
    expect(calls, [WeatherUnit.fahrenheit]);
  });

  testWidgets('changing the place shows its name', (t) async {
    await open(t);
    expect(find.text('Automatic'), findsOneWidget);
    await t.tap(find.text('Change'));
    await t.pumpAndSettle();
    expect(find.text('Vancouver'), findsOneWidget);
  });

  testWidgets('khal connects, or stays offered when it fails', (t) async {
    await open(t);
    await t.tap(find.text('Connect'));
    await t.pumpAndSettle();
    expect(find.text('Connected'), findsOneWidget);
  });

  testWidgets('a lost khal connection is noticed on opening', (t) async {
    await open(t, khal: true, khalWorks: false);
    await t.pumpAndSettle();
    expect(find.text('Connect'), findsOneWidget);
  });

  testWidgets('an import is deleted only after the question', (t) async {
    await open(t, imports: ['work.json', 'home.json']);
    await t.tap(find.bySemanticsLabel('Delete work.json'));
    await t.pumpAndSettle();
    expect(calls, isEmpty);
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    expect(calls, ['work.json']);
    expect(find.text('work.json'), findsNothing);
    expect(find.text('home.json'), findsOneWidget);
  });

  testWidgets('no imports says so, and a narrow window fits', (t) async {
    await open(t, size: const Size(380, 700));
    expect(find.text('No imports'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('add panel returns the choice', (t) async {
    AddChoice? got;
    await t.pumpWidget(
      MaterialApp(
        theme: juneTheme(Brightness.light),
        home: Scaffold(
          body: Builder(
            builder: (c) => TextButton(
              onPressed: () async => got = await showAddPanel(c),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.text('Import calendar file'));
    await t.pumpAndSettle();
    expect(got, AddChoice.importFile);
  });
}
