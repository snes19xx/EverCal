import 'dart:io';

import 'package:ever_cal/june/day_column.dart';
import 'package:ever_cal/june/header.dart';
import 'package:ever_cal/june/home_layout.dart';
import 'package:ever_cal/june/plate.dart';
import 'package:ever_cal/june/theme.dart';
import 'package:ever_cal/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

late File plateFile;

Widget app({
  required bool dayOpen,
  File? plate,
  ValueChanged<DateTime>? onSelect,
  CalendarViewMode mode = CalendarViewMode.month,
}) =>
    MaterialApp(
      theme: juneTheme(Brightness.light),
      home: JuneHomeLayout(
        mode: mode,
        month: DateTime(2026, 12),
        selected: DateTime(2026, 12, 16),
        today: DateTime(2026, 12, 16),
        events: const {},
        weather: null,
        unit: WeatherUnit.celsius,
        plate: plate,
        dayColumnOpen: dayOpen,
        weekScroll: ScrollController(),
        onSelect: onSelect ?? (_) {},
        onPrev: () {},
        onNext: () {},
        onToday: () {},
        onToggleMode: () {},
        onToggleDay: () {},
        onAdd: () {},
        onSettings: () {},
        onEdit: (_) {},
        onDelete: (_) {},
      ),
    );

void size(WidgetTester t, double w, double h) {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  setUpAll(() {
    final dir = Directory.systemTemp.createTempSync('evercal_layout');
    plateFile = File('${dir.path}/p.jpg')
      ..writeAsBytesSync(img.encodeJpg(img.Image(width: 40, height: 60)));
  });

  testWidgets('at 1400 px plate, calendar and day column are present',
      (t) async {
    size(t, 1400, 800);
    await t.pumpWidget(app(dayOpen: true, plate: plateFile));
    await t.pumpAndSettle();
    expect(find.byType(JunePlate), findsOneWidget);
    expect(find.text('December'), findsOneWidget);
    expect(find.byType(JuneDayColumn), findsOneWidget);
  });

  testWidgets('collapsed day column paints nothing', (t) async {
    size(t, 1400, 800);
    await t.pumpWidget(app(dayOpen: false, plate: plateFile));
    await t.pumpAndSettle();
    expect(find.byType(JuneDayColumn), findsNothing);
  });

  testWidgets('selecting a day passes the date up', (t) async {
    size(t, 1400, 800);
    DateTime? got;
    await t.pumpWidget(
        app(dayOpen: false, plate: plateFile, onSelect: (d) => got = d));
    await t.pumpAndSettle();
    await t.tap(find.text('12'));
    expect(got, DateTime(2026, 12, 12));
  });

  testWidgets('at 800 px there is no plate', (t) async {
    size(t, 800, 700);
    await t.pumpWidget(app(dayOpen: true, plate: plateFile));
    await t.pumpAndSettle();
    expect(find.byType(JunePlate), findsNothing);
  });

  testWidgets('at 500 px day column is below the calendar', (t) async {
    size(t, 500, 1000);
    await t.pumpWidget(app(dayOpen: true, plate: plateFile));
    await t.pumpAndSettle();
    final grid = t.getTopLeft(find.text('December')).dy;
    final day = t.getTopLeft(find.byType(JuneDayColumn)).dy;
    expect(day, greaterThan(grid));
    expect(t.takeException(), isNull);
  });

  testWidgets('no plate file gives no plate slot', (t) async {
    size(t, 1400, 800);
    await t.pumpWidget(app(dayOpen: true, plate: null));
    await t.pumpAndSettle();
    expect(find.byType(JunePlate), findsNothing);
  });

  testWidgets('month grid is a compact block like a wall calendar', (t) async {
    size(t, 1400, 900);
    await t.pumpWidget(app(dayOpen: true, plate: plateFile));
    await t.pumpAndSettle();
    final row1 = t.getCenter(find.text('1').first).dy;
    final row2 = t.getCenter(find.text('8')).dy;
    expect(row2 - row1, lessThan(60));
    final title = t.getCenter(find.byType(JuneTitle));
    final grid = t.getCenter(find.text('Thu'));
    expect((title.dx - grid.dx).abs(), lessThan(40));
  });

  testWidgets('controls sit on one line at the bottom right', (t) async {
    size(t, 1400, 900);
    await t.pumpWidget(app(dayOpen: true, plate: plateFile));
    await t.pumpAndSettle();
    final month = t.getCenter(find.text('Month'));
    final settings = t.getCenter(find.text('Settings'));
    expect((month.dy - settings.dy).abs(), lessThan(1));
    expect(settings.dy, greaterThan(900 - 80));
    expect(month.dy, greaterThan(t.getCenter(find.text('31').first).dy));
  });

  testWidgets('week view hides the plate', (t) async {
    size(t, 1920, 1200);
    await t.pumpWidget(
        app(dayOpen: true, plate: plateFile, mode: CalendarViewMode.week));
    await t.pumpAndSettle();
    expect(find.byType(JunePlate), findsNothing);
  });

  testWidgets('switching to week slides the plate out', (t) async {
    size(t, 1000, 650);
    await t.pumpWidget(app(dayOpen: true, plate: plateFile));
    await t.pumpAndSettle();
    final slot = find.byKey(const ValueKey('plate-slot'));
    expect(t.getSize(slot).width, 325);

    await t.pumpWidget(
        app(dayOpen: true, plate: plateFile, mode: CalendarViewMode.week));
    await t.pump(const Duration(milliseconds: 150));
    final mid = t.getSize(slot).width;
    expect(mid, greaterThan(0));
    expect(mid, lessThan(325));

    await t.pumpAndSettle();
    expect(find.byType(JunePlate), findsNothing);
  });

  testWidgets('the plate steps aside when there is no room', (t) async {
    size(t, 880, 650);
    await t.pumpWidget(app(dayOpen: true, plate: plateFile));
    await t.pumpAndSettle();
    expect(find.byType(JunePlate), findsNothing);
  });


  testWidgets('the plate slot is exactly 1:2 at 1000 by 650', (t) async {
    size(t, 1000, 650);
    await t.pumpWidget(app(dayOpen: true, plate: plateFile));
    await t.pumpAndSettle();
    final p = t.getSize(find.byType(JunePlate));
    expect(p.height, 650);
    expect(p.width, 325);
    expect(t.takeException(), isNull);
  });

  testWidgets('the plate slot is exactly 1:2 full screen', (t) async {
    size(t, 1920, 1200);
    await t.pumpWidget(app(dayOpen: true, plate: plateFile));
    await t.pumpAndSettle();
    final p = t.getSize(find.byType(JunePlate));
    expect(p.width, 600);
    final gap = t.getCenter(find.text('8')).dy - t.getCenter(find.text('1').first).dy;
    expect(gap, greaterThan(56));
  });
}
