import 'dart:io';

import 'package:ever_cal/home_screen.dart';
import 'package:ever_cal/june/theme.dart';
import 'package:ever_cal/models.dart';
import 'package:ever_cal/services/storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The test binding answers every request with a 400, so there is no weather.
void main() {
  for (final b in Brightness.values) {
    testWidgets('home builds in ${b.name}, and its panels open', (t) async {
      final tmp = Directory.systemTemp.createTempSync('evercal_smoke');
      addTearDown(() => tmp.deleteSync(recursive: true));
      t.view.physicalSize = const Size(1000, 650);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);

      Future<void> until(Finder f) async {
        for (var i = 0; i < 200 && f.evaluate().isEmpty; i++) {
          await t.runAsync(
            () => Future.delayed(const Duration(milliseconds: 10)),
          );
          await t.pump(const Duration(milliseconds: 20));
        }
        expect(f, findsOneWidget);
      }

      await t.pumpWidget(
        MaterialApp(
          theme: juneTheme(b),
          home: CalendarHome(
            storage: Storage(tmp),
            scheme: AppThemeSetting.auto,
            onScheme: (_) {},
          ),
        ),
      );
      await until(find.text('Settings'));

      await t.tap(find.text('Settings'));
      await until(find.text('Colorscheme'));
      await t.pumpAndSettle();
      await t.tap(find.text('Close').last);
      await t.pumpAndSettle();
      expect(find.text('Colorscheme'), findsNothing);

      await t.tap(find.text('Add'));
      await t.pumpAndSettle();
      await t.tap(find.text('Add event'));
      await t.pumpAndSettle();
      expect(find.text('New event'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
