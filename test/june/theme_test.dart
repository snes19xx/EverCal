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

  test('light event fills are June pale area fills in order', () {
    expect(JuneColors.light.events, const [
      Color(0xFFC9B27C),
      Color(0xFFA8C0B0),
      Color(0xFFD6A99A),
      Color(0xFF9FB2C8),
      Color(0xFFB8A6C4),
      Color(0xFFD3CF9C),
      Color(0xFFC9C6C0),
    ]);
  });

  test('dark event colours are June dark-ground colours in order', () {
    expect(JuneColors.dark.events, const [
      Color(0xFF9DB4DC),
      Color(0xFFD9736A),
      Color(0xFF6FA883),
      Color(0xFFD8B25E),
      Color(0xFFB98BB0),
      Color(0xFFE6DDC5),
    ]);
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

  test('titles are New Computer Modern by day, Newsreader by night', () {
    final day = juneTheme(Brightness.light).textTheme;
    final night = juneTheme(Brightness.dark).textTheme;
    expect(day.displayMedium!.fontFamily, 'NewCM');
    expect(night.displayMedium!.fontFamily, 'Newsreader');
    expect(day.bodyMedium!.fontFamily, 'Figtree');
    expect(night.bodyMedium!.fontFamily, 'Figtree');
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

  test('dark event marks are mixed into slate, never full strength', () {
    final c = JuneColors.dark;
    final colour = eventColor(c, 'Gym');
    final st = eventStyleFor(c, 'Gym', Brightness.dark);
    expect(st.fill, Color.lerp(c.paper, colour, 0.16));
    expect(st.edge, Color.lerp(c.paper, colour, 0.3));
    expect(st.fill.a, 1.0);
  });

  test('light event fills are used as they are', () {
    final c = JuneColors.light;
    expect(eventStyleFor(c, 'Gym', Brightness.light).fill, eventColor(c, 'Gym'));
  });
}
