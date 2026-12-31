import 'package:ever_cal/june/day_column.dart';
import 'package:ever_cal/june/theme.dart';
import 'package:ever_cal/models.dart';
import 'package:ever_cal/services/weather.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final today = DateTime(2026, 12, 16);

final report = WeatherReport(
  current: DayWeather(date: today, temp: -4, kind: WeatherKind.snow),
  daily: {
    for (var i = 0; i < 8; i++)
      DateTime(2026, 12, 16 + i): DayWeather(
          date: DateTime(2026, 12, 16 + i),
          high: 2,
          low: -5,
          kind: WeatherKind.snow),
  },
);

CalendarEvent ev(String title, {int hour = 10, String? location}) =>
    CalendarEvent(
      id: title,
      title: title,
      startTime: DateTime(2026, 12, 19, hour),
      endTime: DateTime(2026, 12, 19, hour + 1),
      location: location,
    );

Widget wrap(DateTime date, List<CalendarEvent> events,
        {void Function(CalendarEvent)? onEdit,
        void Function(CalendarEvent)? onDelete}) =>
    MaterialApp(
      theme: juneTheme(Brightness.light),
      home: Scaffold(
        body: SizedBox(
          width: 260,
          height: 700,
          child: JuneDayColumn(
            date: date,
            today: today,
            events: events,
            weather: report,
            unit: WeatherUnit.celsius,
            onCollapse: () {},
            onEdit: onEdit ?? (_) {},
            onDelete: onDelete ?? (_) {},
          ),
        ),
      ),
    );

void main() {
  testWidgets('no weather line 8 days ahead', (tester) async {
    await tester.pumpWidget(wrap(DateTime(2026, 12, 24), const []));
    expect(find.textContaining('Snow'), findsNothing);
    expect(find.textContaining('snow'), findsNothing);
  });

  testWidgets('forecast sentence 3 days ahead', (tester) async {
    await tester.pumpWidget(wrap(DateTime(2026, 12, 19), const []));
    expect(find.text('Snow, −5° to 2°'), findsOneWidget);
  });

  testWidgets('today shows current conditions', (tester) async {
    await tester.pumpWidget(wrap(today, const []));
    expect(find.text('−4°, snow'), findsOneWidget);
  });

  testWidgets('long title wraps without overflow at 260 px', (tester) async {
    await tester.pumpWidget(wrap(DateTime(2026, 12, 19), [
      ev('Tokyo partnership announcement coordination with the regional '
          'planning office and three other departments'),
    ]));
    expect(tester.takeException(), isNull);
  });

  testWidgets('expand then delete calls onDelete', (tester) async {
    CalendarEvent? deleted;
    await tester.pumpWidget(wrap(DateTime(2026, 12, 19),
        [ev('Seminar', location: 'Sidney Smith')],
        onDelete: (e) => deleted = e));
    await tester.tap(find.text('Seminar'));
    await tester.pumpAndSettle();
    expect(find.text('Sidney Smith'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    expect(deleted?.title, 'Seminar');
  });

  testWidgets('expand then edit calls onEdit', (tester) async {
    CalendarEvent? edited;
    await tester.pumpWidget(wrap(DateTime(2026, 12, 19), [ev('Seminar')],
        onEdit: (e) => edited = e));
    await tester.tap(find.text('Seminar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    expect(edited?.title, 'Seminar');
  });

  testWidgets('only single manual events can be edited', (tester) async {
    for (final e in [
      ev('Weekly').copyWith(rrule: 'FREQ=WEEKLY'),
      ev('Repeat').copyWith(isGenerated: true),
      ev('Import').copyWith(source: EventSource.imported),
      ev('Khal').copyWith(source: EventSource.khal),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(wrap(DateTime(2026, 12, 19), [e]));
      await tester.tap(find.text(e.title));
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsOneWidget);
      expect(find.text('Edit'), findsNothing);
    }
  });

  testWidgets('empty day shows the note', (tester) async {
    await tester.pumpWidget(wrap(DateTime(2026, 12, 19), const []));
    expect(find.text('Nothing on this day'), findsOneWidget);
  });

  testWidgets('hidden events are skipped and the rest sorted', (tester) async {
    await tester.pumpWidget(wrap(DateTime(2026, 12, 19), [
      ev('Late', hour: 15),
      ev('Early', hour: 8),
      ev('Gone', hour: 9).copyWith(isHidden: true),
    ]));
    expect(find.text('Gone'), findsNothing);
    final early = tester.getTopLeft(find.text('Early')).dy;
    final late = tester.getTopLeft(find.text('Late')).dy;
    expect(early, lessThan(late));
  });

  testWidgets('an all-day event says All day', (tester) async {
    await tester.pumpWidget(wrap(DateTime(2026, 12, 19), [
      CalendarEvent(
          id: 'h',
          title: 'Deadline',
          startTime: DateTime(2026, 12, 19),
          endTime: DateTime(2026, 12, 20)),
    ]));
    expect(find.text('All day'), findsOneWidget);
  });
}
