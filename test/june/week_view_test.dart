import 'package:ever_cal/june/theme.dart';
import 'package:ever_cal/june/week_view.dart';
import 'package:ever_cal/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

CalendarEvent ev(String t, DateTime s, DateTime e) =>
    CalendarEvent(id: t, title: t, startTime: s, endTime: e);

Widget wrap(DateTime anyDay, Map<DateTime, List<CalendarEvent>> events) =>
    MaterialApp(
      theme: juneTheme(Brightness.light),
      home: Scaffold(
        body: SizedBox(
          width: 750,
          height: 600,
          child: JuneWeekView(
            anyDayInWeek: anyDay,
            selected: anyDay,
            today: DateTime(2026, 12, 16),
            events: events,
            onSelect: (_) {},
            scroll: ScrollController(initialScrollOffset: 0),
          ),
        ),
      ),
    );

void main() {
  testWidgets('week of Sun 1 Mar 2026 shows Mon 23 Feb to Sun 1 Mar',
      (t) async {
    await t.pumpWidget(wrap(DateTime(2026, 3, 1), const {}));
    final heads = t
        .widgetList<Text>(find.byKey(const ValueKey('week-head')))
        .map((w) => w.data)
        .toList();
    expect(heads.first, 'Mon 23');
    expect(heads.last, 'Sun 1');
  });

  testWidgets('an event on Sunday lands in the seventh column', (t) async {
    final sun = DateTime(2026, 12, 20);
    await t.pumpWidget(wrap(DateTime(2026, 12, 16), {
      sun: [ev('Travel', DateTime(2026, 12, 20, 1), DateTime(2026, 12, 20, 3))]
    }));
    final x = t.getTopLeft(find.text('Travel')).dx;
    final sunHead = t.getTopLeft(find.text('Sun 20')).dx;
    expect((x - sunHead).abs(), lessThan(60));
  });

  testWidgets('overlapping events split the column width', (t) async {
    final d = DateTime(2026, 12, 17);
    await t.pumpWidget(wrap(DateTime(2026, 12, 16), {
      d: [
        ev('A', DateTime(2026, 12, 17, 1), DateTime(2026, 12, 17, 2)),
        ev('B', DateTime(2026, 12, 17, 1), DateTime(2026, 12, 17, 2)),
      ]
    }));
    final a = t.getRect(find.byKey(const ValueKey('block-A')));
    final b = t.getRect(find.byKey(const ValueKey('block-B')));
    expect(a.width, closeTo(b.width, 0.5));
    expect(b.left, greaterThanOrEqualTo(a.right - 0.5));
  });

  testWidgets('a 15 minute event does not overflow', (t) async {
    final d = DateTime(2026, 12, 17);
    await t.pumpWidget(wrap(DateTime(2026, 12, 16), {
      d: [
        ev('Quick sync about the thing', DateTime(2026, 12, 17, 1),
            DateTime(2026, 12, 17, 1, 15))
      ]
    }));
    expect(t.takeException(), isNull);
  });

  testWidgets('an event past midnight stops at the end of the day', (t) async {
    final d = DateTime(2026, 12, 17);
    await t.pumpWidget(wrap(DateTime(2026, 12, 16), {
      d: [ev('Late', DateTime(2026, 12, 17, 23), DateTime(2026, 12, 18, 1))]
    }));
    expect(t.takeException(), isNull);
    final r = t.getRect(find.byKey(const ValueKey('block-Late')));
    expect(r.height, greaterThan(0));
  });

  testWidgets('a repeating title on two days does not crash', (t) async {
    await t.pumpWidget(wrap(DateTime(2026, 12, 16), {
      DateTime(2026, 12, 15): [
        CalendarEvent(
            id: 'g_r1',
            title: 'Gym',
            startTime: DateTime(2026, 12, 15, 7),
            endTime: DateTime(2026, 12, 15, 8))
      ],
      DateTime(2026, 12, 16): [
        CalendarEvent(
            id: 'g_r2',
            title: 'Gym',
            startTime: DateTime(2026, 12, 16, 7),
            endTime: DateTime(2026, 12, 16, 8))
      ],
    }));
    expect(t.takeException(), isNull);
    expect(find.text('Gym'), findsNWidgets(2));
  });

  testWidgets('all-day events sit in the strip, not the hour grid', (t) async {
    await t.pumpWidget(wrap(DateTime(2026, 12, 16), {
      DateTime(2026, 12, 18): [
        CalendarEvent(
            id: 'h',
            title: 'Holiday',
            startTime: DateTime(2026, 12, 18),
            endTime: DateTime(2026, 12, 19))
      ],
    }));
    expect(find.byKey(const ValueKey('allday-h')), findsOneWidget);
    expect(find.byKey(const ValueKey('block-h')), findsNothing);
  });
}
