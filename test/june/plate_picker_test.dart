import 'dart:io';

import 'package:ever_cal/june/plate_picker.dart';
import 'package:ever_cal/june/theme.dart';
import 'package:ever_cal/services/plates.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  late Directory tmp;
  late PlateStore store;
  late List<Map<String, dynamic>> changes;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('evercal_picker');
    store = PlateStore(Directory('${tmp.path}/plates'));
    changes = [];
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  void addPlates(List<String> names) {
    store.dir.createSync(recursive: true);
    for (final n in names) {
      store
          .fileFor(n)
          .writeAsBytesSync(img.encodeJpg(img.Image(width: 4, height: 8)));
    }
  }

  // File work is real, so it needs real time between frames.
  Future<void> settle(WidgetTester t, bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 10)));
      await t.pump(const Duration(milliseconds: 20));
    }
  }

  Future<void> open(
    WidgetTester t, {
    Map<String, dynamic> assignments = const {},
    File? pick,
  }) async {
    t.view.physicalSize = const Size(1000, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: juneTheme(Brightness.light),
        home: Scaffold(
          body: SingleChildScrollView(
            child: JunePlatePicker(
              store: store,
              assignments: assignments,
              month: 12,
              onChanged: changes.add,
              pickFile: () async => pick,
            ),
          ),
        ),
      ),
    );
    await settle(t, () => find.text('Add your own').evaluate().isNotEmpty);
  }

  testWidgets('assigning a plate writes plates[month]', (t) async {
    addPlates(['a.jpg', 'b.jpg']);
    await open(t, assignments: {'1': 'a.jpg'});
    await t.tap(find.bySemanticsLabel('Mar'));
    await t.pump();
    expect(find.text('Plate for March'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('b.jpg'));
    await t.pump();
    expect(changes, [
      {'1': 'a.jpg', '3': 'b.jpg'},
    ]);
  });

  testWidgets('removing an assigned plate leaves that month falling back', (
    t,
  ) async {
    addPlates(['a.jpg', 'b.jpg']);
    await open(t, assignments: {'1': 'a.jpg', '2': 'b.jpg'});
    await t.tap(find.bySemanticsLabel('Remove a.jpg'));
    await t.pumpAndSettle();
    expect(store.fileFor('a.jpg').existsSync(), isTrue);
    await t.tap(find.text('Remove'));
    await settle(t, () => changes.isNotEmpty);
    expect(store.fileFor('a.jpg').existsSync(), isFalse);
    expect(changes, [
      {'2': 'b.jpg'},
    ]);
    expect(resolvePlate(1, changes.last, ['b.jpg']), 'b.jpg');
  });

  testWidgets('no plates shows the note', (t) async {
    await open(t);
    expect(
      find.text('Add a picture to give each month a plate'),
      findsOneWidget,
    );
    expect(find.text('Add your own'), findsOneWidget);
    expect(find.text('Jan'), findsNothing);
  });

  testWidgets('an added picture goes to the chosen month', (t) async {
    final f = File('${tmp.path}/owl.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 4, height: 8)));
    await open(t, pick: f);
    await t.tap(find.text('Add your own'));
    await settle(t, () => changes.isNotEmpty);
    expect(changes, [
      {'12': 'owl.jpg'},
    ]);
    expect(find.bySemanticsLabel('owl.jpg'), findsOneWidget);
  });

  testWidgets('a non-image add shows the toast', (t) async {
    final f = File('${tmp.path}/notes.jpg')..writeAsStringSync('not a picture');
    await open(t, pick: f);
    await t.tap(find.text('Add your own'));
    await settle(
      t,
      () => find.textContaining('not a picture').evaluate().isNotEmpty,
    );
    expect(find.text('That file is not a picture we can read'), findsOneWidget);
    expect(changes, isEmpty);
    await t.pump(const Duration(seconds: 4));
    await t.pumpAndSettle();
  });
}
