import 'dart:io';

import 'package:ever_cal/june/month_view.dart';
import 'package:ever_cal/june/plate.dart';
import 'package:ever_cal/june/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Widget wrap(Widget child) => MaterialApp(
    theme: juneTheme(Brightness.light),
    home: Scaffold(body: SizedBox(width: 700, height: 600, child: child)));

void main() {
  testWidgets('month view shows Mon first', (tester) async {
    await tester.pumpWidget(wrap(JuneMonthView(
      month: DateTime(2026, 12),
      selected: DateTime(2026, 12, 16),
      today: DateTime(2026, 12, 16),
      events: const {},
      onSelect: (_) {},
    )));
    final heads = tester
        .widgetList<Text>(find.byKey(const ValueKey('weekday-head')))
        .map((t) => t.data)
        .toList();
    expect(heads, ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']);
  });

  testWidgets('tapping 12 calls onSelect with that date', (tester) async {
    DateTime? picked;
    await tester.pumpWidget(wrap(JuneMonthView(
      month: DateTime(2026, 12),
      selected: DateTime(2026, 12, 16),
      today: DateTime(2026, 12, 16),
      events: const {},
      onSelect: (d) => picked = d,
    )));
    await tester.tap(find.text('12'));
    expect(picked, DateTime(2026, 12, 12));
  });

  testWidgets('JunePlate with missing file renders nothing', (tester) async {
    await tester.pumpWidget(wrap(JunePlate(file: File('/nope/missing.jpg'))));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('JunePlate with no file renders nothing', (tester) async {
    await tester.pumpWidget(wrap(const JunePlate(file: null)));
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('JunePlate shows the whole picture on its paper', (tester) async {
    final dir = Directory.systemTemp.createTempSync('evercal_plate');
    final f = File('${dir.path}/p.jpg')
      ..writeAsBytesSync(img.encodeJpg(img.Image(width: 40, height: 60)));
    await tester.pumpWidget(wrap(JunePlate(
        file: f, paper: const Color(0xFFF4EEDD))));
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.fit, BoxFit.contain);
    final box = tester.widget<ColoredBox>(find.byKey(const ValueKey('plate-paper')));
    expect(box.color, const Color(0xFFF4EEDD));
  });
}
