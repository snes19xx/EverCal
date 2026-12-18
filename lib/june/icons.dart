/// icons.dart
///
/// The app's line icons, drawn in code on a 24-unit grid: one 1.6 unit
/// stroke, round caps and joins, sized and coloured like the text around them.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/weather.dart';

enum JuneGlyph {
  chevronLeft,
  chevronRight,
  plus,
  minus,
  close,
  settings,
  add,
  importFile,
  folder,
  link,
  pin,
  myLocation,
  search,
  notes,
  delete,
  calendar,
  sun,
  partlyCloudy,
  cloud,
  fog,
  rain,
  snow,
  thunder,
}

JuneGlyph glyphFor(WeatherKind k) => switch (k) {
  WeatherKind.clear => JuneGlyph.sun,
  WeatherKind.partlyCloudy => JuneGlyph.partlyCloudy,
  WeatherKind.fog => JuneGlyph.fog,
  WeatherKind.rain => JuneGlyph.rain,
  WeatherKind.snow => JuneGlyph.snow,
  WeatherKind.thunder => JuneGlyph.thunder,
};

class JuneIcon extends StatelessWidget {
  final JuneGlyph glyph;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  const JuneIcon(
    this.glyph, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style;
    final s = size ?? style.fontSize ?? 14;
    final c = color ?? style.color ?? Theme.of(context).colorScheme.onSurface;
    final icon = SizedBox(
      width: s,
      height: s,
      child: CustomPaint(painter: JuneGlyphPainter(glyph, c)),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: icon);
    return Semantics(label: semanticLabel, child: icon);
  }
}

class JuneGlyphPainter extends CustomPainter {
  final JuneGlyph glyph;
  final Color color;

  JuneGlyphPainter(this.glyph, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height) / 24;
    canvas.save();
    canvas.translate(
      (size.width - unit * 24) / 2,
      (size.height - unit * 24) / 2,
    );
    canvas.scale(unit);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    _draw(canvas, line, fill);
    canvas.restore();
  }

  void _draw(Canvas c, Paint line, Paint fill) {
    switch (glyph) {
      case JuneGlyph.chevronLeft:
        c.drawPath(_poly([(15, 5), (8, 12), (15, 19)]), line);
      case JuneGlyph.chevronRight:
        c.drawPath(_poly([(9, 5), (16, 12), (9, 19)]), line);
      case JuneGlyph.plus:
        _seg(c, line, 5, 12, 19, 12);
        _seg(c, line, 12, 5, 12, 19);
      case JuneGlyph.minus:
        _seg(c, line, 5, 12, 19, 12);
      case JuneGlyph.close:
        _seg(c, line, 6, 6, 18, 18);
        _seg(c, line, 18, 6, 6, 18);
      case JuneGlyph.settings:
        c.drawPath(_gear(), line);
        c.drawCircle(const Offset(12, 12), 2.6, line);
      case JuneGlyph.add:
        _calendar(c, line);
        _seg(c, line, 9.5, 15.5, 14.5, 15.5);
        _seg(c, line, 12, 13, 12, 18);
      case JuneGlyph.importFile:
        c.drawPath(_page(), line);
        _seg(c, line, 12.5, 18, 12.5, 11.5);
        c.drawPath(_poly([(9.8, 14.2), (12.5, 11.5), (15.2, 14.2)]), line);
      case JuneGlyph.folder:
        c.drawPath(
          _poly([
            (3, 6),
            (9, 6),
            (11, 8),
            (21, 8),
            (21, 19),
            (3, 19),
          ], close: true),
          line,
        );
      case JuneGlyph.link:
        // Two chain links at 45 degrees, overlapping in the middle.
        c.save();
        c.translate(12, 12);
        c.rotate(-math.pi / 4);
        c.translate(-12, -12);
        for (final left in [2.5, 10.5]) {
          c.drawRRect(
            RRect.fromLTRBR(left, 9, left + 11, 15, const Radius.circular(3)),
            line,
          );
        }
        c.restore();
      case JuneGlyph.pin:
        c.drawPath(_pin(), line);
        c.drawCircle(const Offset(12, 9.5), 2.2, line);
      case JuneGlyph.myLocation:
        c.drawCircle(const Offset(12, 12), 6, line);
        c.drawCircle(const Offset(12, 12), 1.8, fill);
        _seg(c, line, 12, 2.5, 12, 6);
        _seg(c, line, 12, 18, 12, 21.5);
        _seg(c, line, 2.5, 12, 6, 12);
        _seg(c, line, 18, 12, 21.5, 12);
      case JuneGlyph.search:
        c.drawCircle(const Offset(10.5, 10.5), 6, line);
        _seg(c, line, 15, 15, 20, 20);
      case JuneGlyph.notes:
        c.drawPath(_page(), line);
        _seg(c, line, 9, 12.5, 16, 12.5);
        _seg(c, line, 9, 15.5, 16, 15.5);
        _seg(c, line, 9, 18.5, 13.5, 18.5);
      case JuneGlyph.delete:
        _seg(c, line, 4, 7, 20, 7);
        c.drawPath(_poly([(9.5, 7), (9.5, 4.5), (14.5, 4.5), (14.5, 7)]), line);
        c.drawPath(_poly([(6, 7), (7, 20.5), (17, 20.5), (18, 7)]), line);
        _seg(c, line, 10, 10.5, 10, 17);
        _seg(c, line, 14, 10.5, 14, 17);
      case JuneGlyph.calendar:
        _calendar(c, line);
      case JuneGlyph.sun:
        c.drawCircle(const Offset(12, 12), 4, line);
        for (var i = 0; i < 8; i++) {
          _ray(c, line, const Offset(12, 12), i * 45.0, 6.5, 9);
        }
      case JuneGlyph.partlyCloudy:
        // The sun hides behind the cloud, so I cut the cloud out of it.
        final cloud = _cloud(14, 20, 0.8);
        final sun = Path()
          ..addOval(Rect.fromCircle(center: const Offset(9, 9), radius: 3.2));
        c.save();
        c.clipPath(
          Path.combine(
            PathOperation.difference,
            Path()..addRect(const Rect.fromLTRB(-2, -2, 26, 26)),
            cloud,
          ),
        );
        c.drawPath(sun, line);
        c.restore();
        for (final a in [135.0, 180.0, 225.0, 270.0, 315.0]) {
          _ray(c, line, const Offset(9, 9), a, 5.2, 7);
        }
        c.drawPath(cloud, line);
      case JuneGlyph.cloud:
        c.drawPath(_cloud(12, 18, 1), line);
      case JuneGlyph.fog:
        _seg(c, line, 5, 7, 19, 7);
        _seg(c, line, 3, 11.3, 17, 11.3);
        _seg(c, line, 7, 15.6, 21, 15.6);
        _seg(c, line, 5, 19.9, 15, 19.9);
      case JuneGlyph.rain:
        c.drawPath(_cloud(12, 14, 0.85), line);
        for (final x in [8.0, 12.0, 16.0]) {
          _seg(c, line, x, 17.5, x - 1, 20.5);
        }
      case JuneGlyph.snow:
        c.drawPath(_cloud(12, 14, 0.85), line);
        for (final (x, y) in [(8.0, 18.0), (12.0, 20.5), (16.0, 18.0)]) {
          c.drawCircle(Offset(x, y), 1.2, fill);
        }
      case JuneGlyph.thunder:
        c.drawPath(_cloud(12, 14, 0.85), line);
        c.drawPath(
          _poly([(13, 15.5), (10.2, 19), (13.6, 19), (11, 22.5)]),
          line,
        );
    }
  }

  static void _seg(
    Canvas c,
    Paint p,
    double x1,
    double y1,
    double x2,
    double y2,
  ) => c.drawLine(Offset(x1, y1), Offset(x2, y2), p);

  static void _ray(
    Canvas c,
    Paint p,
    Offset centre,
    double degrees,
    double from,
    double to,
  ) {
    final a = degrees * math.pi / 180;
    final d = Offset(math.cos(a), math.sin(a));
    c.drawLine(centre + d * from, centre + d * to, p);
  }

  static Path _poly(List<(double, double)> pts, {bool close = false}) {
    final p = Path()..moveTo(pts.first.$1, pts.first.$2);
    for (final (x, y) in pts.skip(1)) {
      p.lineTo(x, y);
    }
    if (close) p.close();
    return p;
  }

  static void _calendar(Canvas c, Paint line) {
    c.drawRRect(
      RRect.fromLTRBR(3.5, 5.5, 20.5, 20.5, const Radius.circular(1.5)),
      line,
    );
    _seg(c, line, 3.5, 10, 20.5, 10);
    _seg(c, line, 8, 3.5, 8, 7);
    _seg(c, line, 16, 3.5, 16, 7);
  }

  // A page with its top right corner folded over.
  static Path _page() =>
      _poly([(6, 3), (14, 3), (19, 8), (19, 21), (6, 21)], close: true)
        ..addPath(_poly([(14, 3), (14, 8), (19, 8)]), Offset.zero);

  static Path _gear() {
    const centre = Offset(12, 12);
    Offset at(double deg, double r) {
      final a = deg * math.pi / 180;
      return centre + Offset(math.cos(a), math.sin(a)) * r;
    }

    final p = Path();
    for (var i = 0; i < 6; i++) {
      final a = i * 60.0 - 90;
      final pts = [
        at(a - 20, 6.8),
        at(a - 11, 9.4),
        at(a + 11, 9.4),
        at(a + 20, 6.8),
      ];
      if (i == 0) {
        p.moveTo(pts[0].dx, pts[0].dy);
      } else {
        p.lineTo(pts[0].dx, pts[0].dy);
      }
      for (final q in pts.skip(1)) {
        p.lineTo(q.dx, q.dy);
      }
    }
    return p..close();
  }

  static Path _pin() {
    const r = 6.0;
    final rect = Rect.fromCircle(center: const Offset(12, 9.5), radius: r);
    final start = 150 * math.pi / 180;
    return Path()
      ..moveTo(12, 21)
      ..lineTo(12 + r * math.cos(start), 9.5 + r * math.sin(start))
      ..arcTo(rect, start, 240 * math.pi / 180, false)
      ..close();
  }

  // Three bumps on a flat base, merged into one outline. cx is the centre,
  // base the bottom edge, s the scale (1 spans x 3 to 21).
  static Path _cloud(double cx, double base, double s) {
    Path circle(double x, double y, double r) =>
        Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));
    var p = Path()
      ..addRect(
        Rect.fromLTRB(cx - 5.5 * s, base - 3.5 * s, cx + 5.5 * s, base),
      );
    for (final b in [
      circle(cx - 5.5 * s, base - 3.5 * s, 3.5 * s),
      circle(cx + 5.5 * s, base - 3.5 * s, 3.5 * s),
      circle(cx, base - 7 * s, 5 * s),
    ]) {
      p = Path.combine(PathOperation.union, p, b);
    }
    return p;
  }

  @override
  bool shouldRepaint(JuneGlyphPainter old) =>
      old.glyph != glyph || old.color != color;
}
