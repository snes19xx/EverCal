import 'dart:io';

import 'package:ever_cal/home_screen.dart';
import 'package:ever_cal/june/day_column.dart';
import 'package:ever_cal/june/theme.dart';
import 'package:ever_cal/models.dart';
import 'package:ever_cal/services/ics.dart';
import 'package:ever_cal/services/storage.dart';
import 'package:ever_cal/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// The test binding answers every request with a 400, so there is no weather.
void main() {
  testWidgets('an edit replaces the event on disk, and Today comes back', (
    t,
  ) async {
    final tmp = Directory.systemTemp.createTempSync('evercal_smoke');
    addTearDown(() => tmp.deleteSync(recursive: true));
    t.view.physicalSize = const Size(1000, 650);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final storage = Storage(tmp);
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    storage.manualFile
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(
        eventsToIcs({
          day: [
            CalendarEvent(
              id: 'man_1',
              title: 'Seminar',
              startTime: day,
              endTime: DateTime(day.year, day.month, day.day + 1),
            ),
          ],
        }),
      );

    Future<void> until(bool Function() done) async {
      for (var i = 0; i < 200 && !done(); i++) {
        await t.runAsync(() => Future.delayed(const Duration(milliseconds: 10)));
        await t.pump(const Duration(milliseconds: 20));
      }
      expect(done(), isTrue);
    }

    await t.pumpWidget(
      MaterialApp(
        theme: juneTheme(Brightness.light),
        home: CalendarHome(
          storage: storage,
          scheme: AppThemeSetting.auto,
          onScheme: (_) {},
        ),
      ),
    );
    final row = find.descendant(
      of: find.byType(JuneDayColumn),
      matching: find.text('Seminar'),
    );
    await until(() => row.evaluate().isNotEmpty);

    final title = fmtMonth.format(now);
    await t.tap(find.bySemanticsLabel('Next'));
    await t.pumpAndSettle();
    expect(find.text(title), findsNothing);
    await t.tap(find.text('Today'));
    await t.pumpAndSettle();
    expect(find.text(title), findsOneWidget);

    await t.tap(row);
    await t.pumpAndSettle();
    await t.tap(find.text('Edit'));
    await t.pumpAndSettle();
    await t.enterText(
      find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == 'Event name',
      ),
      'Talk',
    );
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(row, findsNothing);
    await until(
      () => storage.manualFile.readAsStringSync().contains('SUMMARY:Talk'),
    );
    final saved = storage.manualFile.readAsStringSync();
    expect('BEGIN:VEVENT'.allMatches(saved), hasLength(1));
    expect(saved, contains('DTSTART;VALUE=DATE:'));
  });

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
