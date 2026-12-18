import 'package:ever_cal/june/icons.dart';
import 'package:ever_cal/june/theme.dart';
import 'package:ever_cal/services/weather.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('every glyph paints without throwing', (tester) async {
    for (final g in JuneGlyph.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: juneTheme(Brightness.light),
          home: Center(
            child: SizedBox(width: 48, height: 48, child: JuneIcon(g)),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: g.name);
    }
  });

  testWidgets('icon takes the ambient font size and colour', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: DefaultTextStyle(
            style: TextStyle(fontSize: 18, color: Color(0xFF112233)),
            child: JuneIcon(JuneGlyph.plus),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(JuneIcon)), const Size(18, 18));
    final paint = tester.widget<CustomPaint>(
      find.descendant(
        of: find.byType(JuneIcon),
        matching: find.byType(CustomPaint),
      ),
    );
    expect((paint.painter as JuneGlyphPainter).color, const Color(0xFF112233));
  });

  test('glyphFor covers every WeatherKind', () {
    final seen = {for (final k in WeatherKind.values) glyphFor(k)};
    expect(seen.length, WeatherKind.values.length);
  });
}
