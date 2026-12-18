import 'dart:io';

import 'package:ever_cal/services/plates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  late Directory tmp;
  late PlateStore store;
  late File big;
  late File small;
  late File text;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('evercal_plates');
    store = PlateStore(Directory('${tmp.path}/plates'));
    big = File('${tmp.path}/Big Plate.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 3000, height: 2000)));
    small = File('${tmp.path}/fern.jpg')
      ..writeAsBytesSync(img.encodeJpg(img.Image(width: 400, height: 600)));
    text = File('${tmp.path}/notes.jpg')..writeAsStringSync('not a picture');
  });

  tearDown(() => tmp.deleteSync(recursive: true));

  test('add downsizes long edge to 1600', () async {
    final name = await store.add(big);
    final out = img.decodeJpg(store.fileFor(name).readAsBytesSync())!;
    expect(out.width, 1600);
    expect(out.height, 1067);
  });

  test('add keeps small images at their size', () async {
    final name = await store.add(small);
    final out = img.decodeJpg(store.fileFor(name).readAsBytesSync())!;
    expect(out.width, 400);
  });

  test('add rejects a text file and writes nothing', () async {
    await expectLater(store.add(text), throwsFormatException);
    expect(await store.list(), isEmpty);
  });

  test('add twice with the same name gives -2', () async {
    expect(await store.add(small), 'fern.jpg');
    expect(await store.add(small), 'fern-2.jpg');
  });

  test('list on missing folder is empty', () async {
    expect(await store.list(), isEmpty);
  });

  test('remove deletes the file', () async {
    final name = await store.add(small);
    await store.remove(name);
    expect(await store.list(), isEmpty);
  });

  test('resolvePlate uses assignment', () {
    expect(resolvePlate(3, {'3': 'b.jpg'}, ['a.jpg', 'b.jpg']), 'b.jpg');
  });

  test('resolvePlate falls back when assigned file is gone', () {
    expect(resolvePlate(3, {'3': 'gone.jpg'}, ['a.jpg', 'b.jpg']), 'a.jpg');
  });

  test('resolvePlate with no plates is null', () {
    expect(resolvePlate(5, null, []), isNull);
  });
}
