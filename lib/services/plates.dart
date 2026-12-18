/// plates.dart
///
/// The user's plate pictures: copied into the plates folder at 1600 px on
/// the long edge, and picked per month.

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

  Future<void> remove(String name) async {
    final f = fileFor(name);
    if (await f.exists()) await f.delete();
  }
}

List<int>? _shrink(List<int> bytes) {
  var image = img.decodeImage(Uint8List.fromList(bytes));
  if (image == null) return null;
  // I work at a modest size first so trimming a 100 MP scan stays quick.
  image = _fit(image, 2400);
  image = _trimPaper(image);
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

// Old plates sit in wide margins of plain paper. I find the subject by how
// far each pixel is from the corner paper colour, then crop to it with a
// 12% margin, so cover-fit zooms in on the drawing and not the paper.
img.Image _trimPaper(img.Image image) {
  final w = image.width, h = image.height;
  final corners = [
    image.getPixel(2, 2),
    image.getPixel(w - 3, 2),
    image.getPixel(2, h - 3),
    image.getPixel(w - 3, h - 3),
  ];
  num avg(num Function(img.Pixel) f) =>
      corners.map(f).reduce((a, b) => a + b) / 4;
  final pr = avg((p) => p.r), pg = avg((p) => p.g), pb = avg((p) => p.b);

  final cols = List.filled(w, 0), rows = List.filled(h, 0);
  for (var y = 0; y < h; y += 2) {
    for (var x = 0; x < w; x += 2) {
      final p = image.getPixel(x, y);
      final d = (p.r - pr).abs() + (p.g - pg).abs() + (p.b - pb).abs();
      if (d > 60) {
        cols[x]++;
        rows[y]++;
      }
    }
  }

  // A line counts only with enough ink on it, so specks and foxing don't.
  int first(List<int> v, int len) => v.indexWhere((n) => n > len * 0.004);
  int last(List<int> v, int len) => v.lastIndexWhere((n) => n > len * 0.004);
  final x0 = first(cols, h), x1 = last(cols, h);
  final y0 = first(rows, w), y1 = last(rows, w);
  if (x0 < 0 || y0 < 0) return image;

  final sw = x1 - x0, sh = y1 - y0;
  if (sw > w * 0.9 && sh > h * 0.9) return image;

  final mx = (sw * 0.12).round(), my = (sh * 0.12).round();
  final cx0 = (x0 - mx).clamp(0, w - 1), cy0 = (y0 - my).clamp(0, h - 1);
  final cx1 = (x1 + mx).clamp(0, w - 1), cy1 = (y1 + my).clamp(0, h - 1);
  return img.copyCrop(
    image,
    x: cx0,
    y: cy0,
    width: cx1 - cx0 + 1,
    height: cy1 - cy0 + 1,
  );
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
