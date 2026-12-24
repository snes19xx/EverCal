import 'package:ever_cal/june/controls.dart';
import 'package:ever_cal/june/inputs.dart';
import 'package:ever_cal/june/overlays.dart';
import 'package:ever_cal/june/theme.dart';
import 'package:ever_cal/june/tokens.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child, {bool still = false}) => MaterialApp(
  theme: juneTheme(Brightness.light),
  builder: (context, app) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: still),
    child: app!,
  ),
  home: Scaffold(body: Center(child: child)),
);

Future<TestGesture> hover(WidgetTester t, Finder f) async {
  final g = await t.createGesture(kind: PointerDeviceKind.mouse);
  await g.addPointer(location: Offset.zero);
  addTearDown(g.removePointer);
  await g.moveTo(t.getCenter(f));
  await t.pump();
  return g;
}

BoilPainter boil(WidgetTester t) => t
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((p) => p.painter)
    .whereType<BoilPainter>()
    .single;

Color? labelColour(WidgetTester t, String label) =>
    t.widget<Text>(find.text(label)).style!.color;

void main() {
  const c = JuneColors.light;

  group('text button', () {
    testWidgets('disabled ignores taps and takes the rule colour', (t) async {
      await t.pumpWidget(host(const JuneTextButton(label: 'Go', onTap: null)));
      await t.tap(find.text('Go'));
      expect(labelColour(t, 'Go'), c.rule);
    });

    testWidgets('active without a tap still reads as ink', (t) async {
      await t.pumpWidget(
        host(const JuneTextButton(label: 'Month', active: true, onTap: null)),
      );
      expect(labelColour(t, 'Month'), c.ink);
    });

    testWidgets('taps, and Enter works once focused', (t) async {
      var n = 0;
      await t.pumpWidget(host(JuneTextButton(label: 'Go', onTap: () => n++)));
      await t.tap(find.text('Go'));
      expect(n, 1);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(n, 2);
    });
  });

  test('boil outline stays near the box and changes every frame', () {
    const box = Rect.fromLTWH(0, 0, 110, 32);
    final frames = [for (var i = 0; i < 3; i++) boilOutline(box, i)];
    for (final p in frames) {
      final b = p.getBounds();
      expect(box.inflate(2).contains(b.topLeft), isTrue);
      expect(box.inflate(2).contains(b.bottomRight), isTrue);
      final inner = box.deflate(3);
      for (final corner in [
        inner.topLeft,
        inner.topRight,
        inner.bottomRight,
        inner.bottomLeft,
      ]) {
        expect(p.contains(corner), isTrue);
      }
    }
    expect({for (final p in frames) p.getBounds()}, hasLength(3));
  });

  group('boil button', () {
    testWidgets('outline steps every 360 ms only under the pointer', (t) async {
      await t.pumpWidget(host(JuneBoilButton(label: 'Add', onTap: () {})));
      expect(boil(t).frame, isNull);

      final g = await hover(t, find.text('Add'));
      final seen = <int?>[];
      for (var i = 0; i < 4; i++) {
        seen.add(boil(t).frame);
        await t.pump(const Duration(milliseconds: 360));
      }
      expect(seen, [0, 1, 2, 0]);

      await g.moveTo(Offset.zero);
      await t.pumpAndSettle();
      expect(boil(t).frame, isNull);
    });

    testWidgets('reduced motion changes only the border colour', (t) async {
      await t.pumpWidget(
        host(JuneBoilButton(label: 'Add', onTap: () {}), still: true),
      );
      expect(boil(t).border, c.rule);
      await hover(t, find.text('Add'));
      await t.pump(const Duration(seconds: 1));
      expect(boil(t).border, c.accent);
      expect(boil(t).frame, isNull);
      expect(boil(t).sweep, 0);
    });

    testWidgets('taps', (t) async {
      var n = 0;
      await t.pumpWidget(host(JuneBoilButton(label: 'Add', onTap: () => n++)));
      await t.tap(find.text('Add'));
      expect(n, 1);
    });
  });

  testWidgets('segmented calls onChanged with the tapped value', (t) async {
    final got = <int>[];
    await t.pumpWidget(
      host(
        JuneSegmented<int>(
          options: const [(1, 'Dark'), (2, 'Light'), (3, 'Auto')],
          value: 1,
          onChanged: got.add,
        ),
      ),
    );
    await t.tap(find.text('Auto'));
    await t.tap(find.text('Dark'));
    expect(got, [3], reason: 'the selected option has nothing to change');
  });

  testWidgets('press lifts on hover and stays put when motion is off', (
    t,
  ) async {
    Widget tile() => JunePress(
      onTap: () {},
      child: const SizedBox(key: ValueKey('tile'), width: 40, height: 40),
    );
    final tileFinder = find.byKey(const ValueKey('tile'));

    await t.pumpWidget(host(tile()));
    final rest = t.getTopLeft(tileFinder).dy;
    final g = await hover(t, tileFinder);
    await t.pumpAndSettle();
    expect(t.getTopLeft(tileFinder).dy, rest - 3);
    await g.moveTo(Offset.zero);

    await t.pumpWidget(host(tile(), still: true));
    await t.pumpAndSettle();
    await g.moveTo(t.getCenter(tileFinder));
    await t.pumpAndSettle();
    expect(t.getTopLeft(tileFinder).dy, rest);
  });

  testWidgets('field shows its placeholder until something is typed', (
    t,
  ) async {
    final text = TextEditingController();
    addTearDown(text.dispose);
    await t.pumpWidget(
      host(JuneField(controller: text, placeholder: 'Event name')),
    );
    expect(find.text('Event name'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Seminar');
    expect(text.text, 'Seminar');
  });

  group('time field', () {
    Future<List<TimeOfDay>> pump(WidgetTester t, TimeOfDay start) async {
      final got = <TimeOfDay>[];
      var value = start;
      await t.pumpWidget(
        host(
          StatefulBuilder(
            builder: (_, set) => JuneTimeField(
              value: value,
              onChanged: (v) => set(() {
                got.add(v);
                value = v;
              }),
            ),
          ),
        ),
      );
      return got;
    }

    Future<void> type(WidgetTester t, String s) async {
      await t.enterText(find.byType(TextField), s);
      FocusManager.instance.primaryFocus!.unfocus();
      await t.pump();
    }

    testWidgets('reverts 25:99 on blur', (t) async {
      final got = await pump(t, const TimeOfDay(hour: 9, minute: 30));
      await type(t, '25:99');
      expect(find.text('09:30'), findsOneWidget);
      expect(got, isEmpty);
    });

    testWidgets('reads 1405 and 7 as times', (t) async {
      final got = await pump(t, const TimeOfDay(hour: 9, minute: 30));
      await type(t, '1405');
      expect(find.text('14:05'), findsOneWidget);
      await type(t, '7');
      expect(find.text('07:00'), findsOneWidget);
      expect(got, const [
        TimeOfDay(hour: 14, minute: 5),
        TimeOfDay(hour: 7, minute: 0),
      ]);
    });

    testWidgets('stepping up from 23:50 gives 00:05', (t) async {
      final got = await pump(t, const TimeOfDay(hour: 23, minute: 50));
      await t.tap(find.bySemanticsLabel('Later'));
      await t.pump();
      expect(got, const [TimeOfDay(hour: 0, minute: 5)]);
      expect(find.text('00:05'), findsOneWidget);
    });

    testWidgets('stepping down from 00:05 gives 23:50', (t) async {
      final got = await pump(t, const TimeOfDay(hour: 0, minute: 5));
      await t.tap(find.bySemanticsLabel('Earlier'));
      expect(got, const [TimeOfDay(hour: 23, minute: 50)]);
    });

    testWidgets('a step starts from what was just typed', (t) async {
      final got = await pump(t, const TimeOfDay(hour: 9, minute: 0));
      await t.enterText(find.byType(TextField), '12:00');
      await t.tap(find.bySemanticsLabel('Later'));
      await t.pump();
      expect(got.last, const TimeOfDay(hour: 12, minute: 15));
      expect(find.text('12:15'), findsOneWidget);
    });
  });

  group('confirm', () {
    Future<List<bool>> open(WidgetTester t) async {
      final got = <bool>[];
      await t.pumpWidget(
        host(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => got.add(
                await confirmJune(
                  context,
                  title: 'Delete this import?',
                  confirmLabel: 'Delete',
                  destructive: true,
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.text('Delete this import?'), findsOneWidget);
      return got;
    }

    testWidgets('returns false on a tap outside', (t) async {
      final got = await open(t);
      await t.tapAt(const Offset(10, 10));
      await t.pumpAndSettle();
      expect(got, [false]);
    });

    testWidgets('returns false on Escape', (t) async {
      final got = await open(t);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(got, [false]);
    });

    testWidgets('returns true from the confirm button', (t) async {
      final got = await open(t);
      await t.tap(find.text('Delete'));
      await t.pumpAndSettle();
      expect(got, [true]);
    });

    testWidgets('a tap on the panel itself keeps it open', (t) async {
      final got = await open(t);
      await t.tap(find.text('Delete this import?'));
      await t.pumpAndSettle();
      expect(got, isEmpty);
      expect(find.text('Delete this import?'), findsOneWidget);
    });
  });

  group('toast', () {
    late BuildContext context;
    Future<void> pump(WidgetTester t) => t.pumpWidget(
      host(
        Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );

    testWidgets('a second one replaces the first', (t) async {
      await pump(t);
      showJuneToast(context, 'Import added');
      await t.pump(const Duration(seconds: 1));
      showJuneToast(context, 'Import deleted');
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Import added'), findsNothing);
      expect(find.text('Import deleted'), findsOneWidget);
      await t.pumpAndSettle(const Duration(seconds: 4));
    });

    testWidgets('is gone after its three seconds', (t) async {
      await pump(t);
      showJuneToast(context, 'Import added');
      await t.pump();
      await t.pump(const Duration(milliseconds: 2500));
      expect(find.text('Import added'), findsOneWidget);
      await t.pump(const Duration(milliseconds: 600));
      await t.pumpAndSettle();
      expect(find.text('Import added'), findsNothing);
    });
  });
}
