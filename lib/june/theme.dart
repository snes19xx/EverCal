/// theme.dart
///
/// Builds the one June ThemeData per brightness and exposes the token set as
/// a ThemeExtension so colours animate with the light/dark change.

import 'package:flutter/material.dart';

import 'tokens.dart';

class JuneTheme extends ThemeExtension<JuneTheme> {
  final JuneColors c;
  const JuneTheme(this.c);

  @override
  JuneTheme copyWith({JuneColors? c}) => JuneTheme(c ?? this.c);

  @override
  JuneTheme lerp(ThemeExtension<JuneTheme>? other, double t) {
    if (other is! JuneTheme) return this;
    return JuneTheme(JuneColors.lerp(c, other.c, t));
  }
}

ThemeData juneTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final c = dark ? JuneColors.dark : JuneColors.light;

  // Serif is for names and titles only; labels, numbers, controls and
  // running interface text are sans, as June's interface register asks.
  // Headings stay regular weight: size and space carry rank.
  // New Computer Modern's hairlines fade on slate, so night has a sturdier one.
  TextStyle serif(double size, Color color, {double height = 1.2}) => TextStyle(
    fontFamily: dark ? JuneFonts.serifNight : JuneFonts.serif,
    fontSize: size,
    fontWeight: FontWeight.w400,
    height: height,
    color: color,
  );
  TextStyle sans(double size, Color color, {double height = 1.45}) => TextStyle(
    fontFamily: JuneFonts.sans,
    fontSize: size,
    fontWeight: FontWeight.w400,
    // Figtree's file opens at its lightest weight.
    fontVariations: const [FontVariation('wght', 400)],
    height: height,
    color: color,
  );

  final text = TextTheme(
    displayLarge: serif(48, c.ink, height: 1.02),
    displayMedium: serif(40, c.ink, height: 1.05),
    displaySmall: serif(34, c.ink, height: 1.1),
    headlineLarge: serif(34, c.ink, height: 1.1),
    headlineMedium: serif(27, c.ink, height: 1.15),
    headlineSmall: serif(24, c.ink),
    titleLarge: serif(20, c.ink),
    titleMedium: sans(15.5, c.ink),
    titleSmall: sans(13.5, c.ink),
    bodyLarge: sans(15.5, c.body, height: 1.5),
    bodyMedium: sans(13.5, c.body),
    bodySmall: sans(12.5, c.muted),
    labelLarge: sans(13.5, c.ink),
    labelMedium: sans(12.5, c.muted),
    labelSmall: sans(11.5, c.muted),
  );

  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.accent,
    onPrimary: c.paper,
    secondary: c.accent,
    onSecondary: c.paper,
    error: c.alert,
    onError: c.paper,
    surface: c.paper,
    onSurface: c.ink,
    surfaceContainerHighest: c.paper,
    outline: c.rule,
    outlineVariant: c.rule,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.paper,
    canvasColor: c.paper,
    fontFamily: JuneFonts.sans,
    textTheme: text,
    dividerColor: c.rule,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    splashColor: Colors.transparent,
    extensions: [JuneTheme(c)],
  );
}

// Both title faces sit on New Computer Modern's baseline, so titles don't
// jump between day and night.
StrutStyle juneStrut(TextStyle s) => StrutStyle(
  fontFamily: JuneFonts.serif,
  fontSize: s.fontSize,
  height: s.height,
  forceStrutHeight: true,
);

JuneColors juneOf(BuildContext context) =>
    Theme.of(context).extension<JuneTheme>()!.c;

Color eventColor(JuneColors c, String title) =>
    c.events[title.hashCode.abs() % c.events.length];

class EventStyle {
  final Color fill;
  final Color edge;
  final Color text;
  const EventStyle(this.fill, this.edge, this.text);
}

// Light paper takes the pale fill as is with ink on it. On slate the
// colour is mixed into the ground itself, so it reads as a quiet tint and
// never glows.
EventStyle eventStyleFor(JuneColors c, String title, Brightness b) {
  final colour = eventColor(c, title);
  if (b == Brightness.dark) {
    return EventStyle(
      Color.lerp(c.paper, colour, 0.16)!,
      Color.lerp(c.paper, colour, 0.3)!,
      c.ink,
    );
  }
  return EventStyle(colour, colour, c.ink);
}

EventStyle eventStyle(BuildContext context, String title) =>
    eventStyleFor(juneOf(context), title, Theme.of(context).brightness);
