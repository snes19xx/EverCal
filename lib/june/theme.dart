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
  final c = brightness == Brightness.dark ? JuneColors.dark : JuneColors.light;

  // Serif is for names and titles only; labels, numbers, controls and
  // running interface text are sans, as June's interface register asks.
  // Headings stay regular weight: size and space carry rank.
  TextStyle serif(double size, Color color, {double height = 1.2}) => TextStyle(
    fontFamily: JuneFonts.serif,
    fontSize: size,
    fontWeight: FontWeight.w400,
    height: height,
    color: color,
  );
  TextStyle sans(double size, Color color, {double height = 1.45}) => TextStyle(
    fontFamily: JuneFonts.sans,
    fontSize: size,
    fontWeight: FontWeight.w400,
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
    titleMedium: sans(16, c.ink),
    titleSmall: sans(14, c.ink),
    bodyLarge: sans(16, c.body, height: 1.5),
    bodyMedium: sans(14, c.body),
    bodySmall: sans(13, c.muted),
    labelLarge: sans(14, c.ink),
    labelMedium: sans(13, c.muted),
    labelSmall: sans(12, c.muted),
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
// dark-ground colour is laid thin with a full-strength edge, so it stays a
// mark on the ground rather than a lit tile.
EventStyle eventStyle(BuildContext context, String title) {
  final c = juneOf(context);
  final colour = eventColor(c, title);
  if (Theme.of(context).brightness == Brightness.dark) {
    return EventStyle(
      colour.withValues(alpha: 0.22),
      colour.withValues(alpha: 0.75),
      c.ink,
    );
  }
  return EventStyle(colour, colour, c.ink);
}
