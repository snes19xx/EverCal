/// plates.dart
///
/// The user's plate pictures: copied whole into the plates folder at 1600 px
/// on the long edge, and picked per month.

import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

class PlateStore {
  final Directory dir;
  PlateStore(this.dir);

  File fileFor(String name) => File('${dir.path}/$name');

  Future<List<String>> list() async {
    if (!await dir.exists()) return [];
    final names = <String>[];
    await for (final e in dir.list(followLinks: false)) {
      if (e is File && e.path.toLowerCase().endsWith('.jpg')) {
        names.add(e.uri.pathSegments.last);
      }
    }
    return names..sort();
  }

  // I decode off the UI thread because scans of old plates can be over
  // 100 megapixels.
  Future<String> add(File source) async {
    final bytes = await source.readAsBytes();
    final jpg = await Isolate.run(() => _shrink(bytes));
    if (jpg == null) throw const FormatException('not a picture');

    await dir.create(recursive: true);
    final stem = _stem(source.uri.pathSegments.last);
    var name = '$stem.jpg';
    for (var i = 2; await fileFor(name).exists(); i++) {
      name = '$stem-$i.jpg';
    }
    await fileFor(name).writeAsBytes(jpg);
    return name;
  }

  final _paper = <String, (int, int, int)?>{};

  Future<(int, int, int)?> paperColour(String name) async {
    if (_paper.containsKey(name)) return _paper[name];
    final f = fileFor(name);
    if (!await f.exists()) return null;
    final bytes = await f.readAsBytes();
    return _paper[name] = await Isolate.run(() => _corners(bytes));
  }

  Future<void> remove(String name) async {
    _paper.remove(name);
    final f = fileFor(name);
    if (await f.exists()) await f.delete();
  }
}

List<int>? _shrink(List<int> bytes) {
  var image = img.decodeImage(Uint8List.fromList(bytes));
  if (image == null) return null;
  return img.encodeJpg(_fit(image, 1600), quality: 82);
}

img.Image _fit(img.Image image, int longEdge) {
  if (image.width >= image.height && image.width > longEdge) {
    return img.copyResize(image, width: longEdge);
  }
  if (image.height > image.width && image.height > longEdge) {
    return img.copyResize(image, height: longEdge);
  }
  return image;
}

// The plate's own paper: the average of its four corners, as 0 to 255 RGB.
(int, int, int)? _corners(List<int> bytes) {
  final image = img.decodeImage(Uint8List.fromList(bytes));
  if (image == null) return null;
  final small = _fit(image, 200);
  final w = small.width, h = small.height;
  final px = [
    small.getPixel(1, 1),
    small.getPixel(w - 2, 1),
    small.getPixel(1, h - 2),
    small.getPixel(w - 2, h - 2),
  ];
  int avg(num Function(img.Pixel) f) =>
      (px.map(f).reduce((a, b) => a + b) / 4).round();
  return (avg((p) => p.r), avg((p) => p.g), avg((p) => p.b));
}

String _stem(String filename) {
  final dot = filename.lastIndexOf('.');
  final base = dot > 0 ? filename.substring(0, dot) : filename;
  final clean = base.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
  return clean.isEmpty ? 'plate' : clean;
}

// The assigned plate if it still exists, else one of the user's plates
// picked by month so the same month always gets the same one.
String? resolvePlate(
  int month,
  Map<String, dynamic>? assignments,
  List<String> available,
) {
  if (available.isEmpty) return null;
  final assigned = assignments?['$month'];
  if (assigned is String && available.contains(assigned)) return assigned;
  return available[(month - 1) % available.length];
}
