import 'package:ever_cal/june/theme.dart';
import 'package:ever_cal/june/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('light paper is FDFBF7', () {
    expect(juneTheme(Brightness.light).scaffoldBackgroundColor,
        const Color(0xFFFDFBF7));
  });

  test('dark accent is A7C080', () {
    final t = juneTheme(Brightness.dark).extension<JuneTheme>()!;
    expect(t.c.accent, const Color(0xFFA7C080));
  });

  test('no event colour equals accent or alert in either mode', () {
    for (final c in [JuneColors.light, JuneColors.dark]) {
      expect(c.events, isNot(contains(c.accent)));
      expect(c.events, isNot(contains(c.alert)));
    }
  });

  test('eventColor is stable for a title', () {
    expect(eventColor(JuneColors.light, 'Seminar'),
        eventColor(JuneColors.light, 'Seminar'));
  });

  test('JuneColors.lerp returns the ends', () {
    expect(JuneColors.lerp(JuneColors.light, JuneColors.dark, 0).paper,
        JuneColors.light.paper);
    expect(JuneColors.lerp(JuneColors.light, JuneColors.dark, 1).paper,
        JuneColors.dark.paper);
  });

  test('interface text defaults to sans, names and titles to serif', () {
    final t = juneTheme(Brightness.light).textTheme;
    expect(t.bodyMedium!.fontFamily, JuneFonts.sans);
    expect(t.labelLarge!.fontFamily, JuneFonts.sans);
    expect(t.titleMedium!.fontFamily, JuneFonts.sans);
    expect(t.displayMedium!.fontFamily, JuneFonts.serif);
    expect(t.headlineSmall!.fontFamily, JuneFonts.serif);
    expect(t.titleLarge!.fontFamily, JuneFonts.serif);
  });
}
