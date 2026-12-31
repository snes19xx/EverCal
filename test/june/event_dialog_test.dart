import 'package:ever_cal/june/controls.dart';
import 'package:ever_cal/june/date_picker.dart';
import 'package:ever_cal/june/event_dialog.dart';
import 'package:ever_cal/june/inputs.dart';
import 'package:ever_cal/june/location_dialog.dart';
import 'package:ever_cal/june/theme.dart';
import 'package:ever_cal/models.dart';
import 'package:ever_cal/services/ics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Opens a dialog from a button and keeps what it returned.
class Opened<T> {
  T? result;
  bool closed = false;
}

Future<Opened<T>> open<T>(
  WidgetTester t,
  Future<T?> Function(BuildContext) show, {
  Size size = const Size(1000, 650),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final o = Opened<T>();
  await t.pumpWidget(
    MaterialApp(
      theme: juneTheme(Brightness.light),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              o.result = await show(context);
              o.closed = true;
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
  return o;
}

Future<Opened<CalendarEvent>> openEvent(
  WidgetTester t, {
  Size size = const Size(1000, 650),
  CalendarEvent? editing,
  int hour = 14,
}) => open(
  t,
  (c) => showEventDialog(
    c,
    initialDate: DateTime(2026, 12, 24),
    editing: editing,
    now: DateTime(2026, 12, 24, hour, 20),
  ),
  size: size,
);

Finder field(String placeholder) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.hintText == placeholder,
);

Finder timeField(int i) => find
    .byWidgetPredicate((w) => w is TextField && w.decoration?.hintText == null)
    .at(i);

bool canSave(WidgetTester t) =>
    t
        .widget<JuneBoilButton>(find.widgetWithText(JuneBoilButton, 'Save'))
        .onTap !=
    null;

void main() {
  group('event dialog', () {
    testWidgets('starts on the hour and lasts an hour', (t) async {
      final o = await openEvent(t);
      expect(canSave(t), isFalse);
      await t.enterText(field('Event name'), 'Seminar');
      await t.pump();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      final e = o.result!;
      expect(e.startTime, DateTime(2026, 12, 24, 14));
      expect(e.endTime, DateTime(2026, 12, 24, 15));
      expect(e.source, EventSource.manual);
      expect(e.sourceId, 'manual');
      expect(e.rrule, isNull);
      expect(
        e.id,
        'man_${fnv1aHex('manual|Seminar|2026-12-24T14:00:00.000|2026-12-24T15:00:00.000|null')}',
      );
    });

    testWidgets('weekly repeat produces the same rrule as before', (t) async {
      final o = await openEvent(t);
      await t.enterText(field('Event name'), 'Seminar');
      await t.tap(find.text('Weekly'));
      await t.pump();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(o.result!.rrule, 'FREQ=WEEKLY');
    });

    // At 23:00 the end is already past midnight.
    for (final hour in [14, 23]) {
      testWidgets('all day at $hour:00 is that one day', (t) async {
        final o = await openEvent(t, hour: hour);
        await t.enterText(field('Event name'), 'Holiday');
        await t.tap(find.text('All day'));
        await t.pump();
        expect(find.byType(JuneTimeField), findsNothing);
        await t.tap(find.text('Save'));
        await t.pumpAndSettle();
        expect(o.result!.startTime, DateTime(2026, 12, 24));
        expect(o.result!.endTime, DateTime(2026, 12, 25));
      });

      testWidgets('all day off again at $hour:00 lasts an hour', (t) async {
        final o = await openEvent(t, hour: hour);
        await t.enterText(field('Event name'), 'Seminar');
        await t.tap(find.text('All day'));
        await t.pump();
        await t.tap(find.text('All day'));
        await t.pump();
        await t.tap(find.text('Save'));
        await t.pumpAndSettle();
        expect(o.result!.startTime, DateTime(2026, 12, 24, hour));
        expect(o.result!.endTime, DateTime(2026, 12, 24, hour + 1));
      });
    }

    testWidgets('editing starts from the event', (t) async {
      final o = await openEvent(
        t,
        editing: CalendarEvent(
          id: 'man_1',
          title: 'Seminar',
          startTime: DateTime(2026, 12, 10, 9, 15),
          endTime: DateTime(2026, 12, 10, 11),
          location: 'Room 5',
          description: 'slides',
        ),
      );
      expect(find.text('Edit event'), findsOneWidget);
      await t.enterText(field('Event name'), 'Talk');
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      final e = o.result!;
      expect(e.title, 'Talk');
      expect(e.startTime, DateTime(2026, 12, 10, 9, 15));
      expect(e.endTime, DateTime(2026, 12, 10, 11));
      expect(e.location, 'Room 5');
      expect(e.description, 'slides');
    });

    for (final end in [DateTime(2026, 12, 10, 11, 45), DateTime(2026, 12, 11)]) {
      testWidgets('all day on and off gives back an end at $end', (t) async {
        final o = await openEvent(
          t,
          editing: CalendarEvent(
            id: 'man_1',
            title: 'Seminar',
            startTime: DateTime(2026, 12, 10, 9, 30),
            endTime: end,
          ),
        );
        await t.tap(find.text('All day'));
        await t.pump();
        await t.tap(find.text('All day'));
        await t.pump();
        await t.tap(find.text('Save'));
        await t.pumpAndSettle();
        expect(o.result!.startTime, DateTime(2026, 12, 10, 9, 30));
        expect(o.result!.endTime, end);
      });
    }

    testWidgets('saving an all-day event as it was keeps its days', (t) async {
      final o = await openEvent(
        t,
        editing: CalendarEvent(
          id: 'man_1',
          title: 'Conference',
          startTime: DateTime(2026, 12, 3),
          endTime: DateTime(2026, 12, 6),
        ),
      );
      expect(find.text('Sat, Dec 5'), findsOneWidget);
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(o.result!.startTime, DateTime(2026, 12, 3));
      expect(o.result!.endTime, DateTime(2026, 12, 6));
    });

    testWidgets('end before start disables save', (t) async {
      await openEvent(t);
      await t.enterText(field('Event name'), 'Seminar');
      await t.enterText(timeField(1), '13:00');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump();
      expect(find.text('Ends before it starts'), findsOneWidget);
      expect(canSave(t), isFalse);
    });

    testWidgets('moving the start takes the end with it', (t) async {
      final o = await openEvent(t);
      await t.enterText(field('Event name'), 'Seminar');
      await t.enterText(timeField(0), '23:30');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump();
      await t.tap(find.text('30').last);
      await t.pump();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(o.result!.startTime, DateTime(2026, 12, 30, 23, 30));
      expect(o.result!.endTime, DateTime(2026, 12, 31, 0, 30));
    });

    testWidgets('the month sets the end once its date is picked', (t) async {
      final o = await openEvent(t);
      await t.enterText(field('Event name'), 'Trip');
      await t.tap(find.text('Thu, Dec 24').last);
      await t.pump();
      await t.tap(find.text('26'));
      await t.pump();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(o.result!.startTime, DateTime(2026, 12, 24, 14));
      expect(o.result!.endTime, DateTime(2026, 12, 26, 15));
    });

    testWidgets('a time still being typed is saved', (t) async {
      final o = await openEvent(t);
      await t.enterText(field('Event name'), 'Seminar');
      await t.enterText(timeField(1), '1745');
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(o.result!.endTime, DateTime(2026, 12, 24, 17, 45));
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

    testWidgets('fits the 1000x650 window without scrolling', (t) async {
      await openEvent(t);
      expect(t.takeException(), isNull);
      final scroll = t.state<ScrollableState>(find.byType(Scrollable).first);
      expect(scroll.position.maxScrollExtent, 0);
    });

    testWidgets('fits a narrow window', (t) async {
      await openEvent(t, size: const Size(420, 700));
      expect(t.takeException(), isNull);
    });
  });

  group('date picker', () {
    Future<List<DateTime>> pump(WidgetTester t) async {
      final picked = <DateTime>[];
      await t.pumpWidget(
        MaterialApp(
          theme: juneTheme(Brightness.light),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 238,
                child: JuneDatePicker(
                  value: DateTime(2026, 12, 24),
                  onChanged: picked.add,
                ),
              ),
            ),
          ),
        ),
      );
      return picked;
    }

    testWidgets('starts on Monday', (t) async {
      await pump(t);
      final heads = t
          .widgetList<Text>(find.byKey(const ValueKey('weekday-head')))
          .map((w) => w.data)
          .toList();
      expect(heads.first, 'Mon');
      expect(heads, hasLength(7));
    });

    testWidgets('steps across the year and reports the day', (t) async {
      final picked = await pump(t);
      expect(find.text('December 2026'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Next month'));
      await t.pump();
      expect(find.text('January 2027'), findsOneWidget);
      await t.tap(find.text('15'));
      expect(picked, [DateTime(2027, 1, 15)]);
    });
  });

  group('location dialog', () {
    Future<Opened<Map<String, dynamic>>> openLocation(WidgetTester t) =>
        open(t, (c) => showLocationDialog(c, unit: WeatherUnit.celsius));

    testWidgets('returns the auto choice', (t) async {
      final o = await openLocation(t);
      await t.tap(find.text('Fahrenheit'));
      await t.pump();
      await t.tap(find.text('Use automatic location'));
      await t.pumpAndSettle();
      expect(o.result, {'useAuto': true, 'unit': WeatherUnit.fahrenheit});
    });

    testWidgets('returns the typed city', (t) async {
      final o = await openLocation(t);
      await t.enterText(field('City name'), 'Vancouver');
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(o.result, {'city': 'Vancouver', 'unit': WeatherUnit.celsius});
    });
  });

  group('recurring delete', () {
    for (final (label, value) in [
      ('This event', 'one'),
      ('This and following', 'following'),
      ('All events', 'all'),
      ('Cancel', null),
    ]) {
      testWidgets('$label gives $value', (t) async {
        final o = await open(t, askRecurringDelete);
        await t.tap(find.text(label));
        await t.pumpAndSettle();
        expect(o.closed, isTrue);
        expect(o.result, value);
      });
    }

    testWidgets('Escape gives nothing', (t) async {
      final o = await open(t, askRecurringDelete);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(o.closed, isTrue);
      expect(o.result, isNull);
    });
  });
}
