/// tokens.dart
///
/// June's colours, type families and motion curves. Components read colours
/// by role from here and never hard-code a value.

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

class JuneColors {
  final Color paper;
  final Color ink;
  final Color body;
  final Color muted;
  final Color rule;
  final Color accent;
  // The deeper partner of the accent, for small green text on light paper.
  final Color accentDeep;
  final Color alert;
  final List<Color> events;

  const JuneColors({
    required this.paper,
    required this.ink,
    required this.body,
    required this.muted,
    required this.rule,
    required this.accent,
    required this.accentDeep,
    required this.alert,
    required this.events,
  });

  // Event fills are June's own categorical sets: the pale area fills on
  // light paper, the dark-ground set on slate. Used in palette order.
  static const light = JuneColors(
    paper: Color(0xFFFDFBF7),
    ink: Color(0xFF2D353B),
    body: Color(0xFF4A5048),
    muted: Color(0xFF706868),
    rule: Color(0xFFD0C9BA),
    accent: Color(0xFF4F7942),
    accentDeep: Color(0xFF356B3A),
    alert: Color(0xFFC94040),
    events: [
      Color(0xFFC9B27C),
      Color(0xFFA8C0B0),
      Color(0xFFD6A99A),
      Color(0xFF9FB2C8),
      Color(0xFFB8A6C4),
      Color(0xFFD3CF9C),
      Color(0xFFC9C6C0),
    ],
  );

  static const dark = JuneColors(
    paper: Color(0xFF1A1A1C),
    ink: Color(0xFFECE6DC),
    body: Color(0xFF859289),
    muted: Color(0xFF9DA9A0),
    rule: Color(0xFF475258),
    accent: Color(0xFFA7C080),
    accentDeep: Color(0xFFA7C080),
    alert: Color(0xFFE67E80),
    events: [
      Color(0xFF9DB4DC),
      Color(0xFFD9736A),
      Color(0xFF6FA883),
      Color(0xFFD8B25E),
      Color(0xFFB98BB0),
      Color(0xFFE6DDC5),
    ],
  );

  static JuneColors lerp(JuneColors a, JuneColors b, double t) {
    Color l(Color x, Color y) => Color.lerp(x, y, t)!;
    return JuneColors(
      paper: l(a.paper, b.paper),
      ink: l(a.ink, b.ink),
      body: l(a.body, b.body),
      muted: l(a.muted, b.muted),
      rule: l(a.rule, b.rule),
      accent: l(a.accent, b.accent),
      accentDeep: l(a.accentDeep, b.accentDeep),
      alert: l(a.alert, b.alert),
      // The two sets differ in length, so I swap rather than blend them.
      events: t < 0.5 ? a.events : b.events,
    );
  }
}

class JuneFonts {
  static const serif = 'NewCM';
  static const serifNight = 'Newsreader';
  static const sans = 'Figtree';
  static const italic = 'Lora';
  static const mono = 'CMUTypewriter';
  static const math = 'LMMath';
}

const Cubic juneSpring = Cubic(0.34, 1.56, 0.64, 1);
const Cubic juneCalm = Cubic(0.2, 0.7, 0.2, 1);
const Duration juneFade = Duration(milliseconds: 450);

const List<FontFeature> juneTabular = [FontFeature.tabularFigures()];
