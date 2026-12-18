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

  // Headings stay regular weight: size and space carry rank, never bold.
  TextStyle s(double size, Color color, {double height = 1.4}) => TextStyle(
        fontFamily: JuneFonts.serif,
        fontSize: size,
        fontWeight: FontWeight.w400,
        height: height,
        color: color,
      );

  final text = TextTheme(
    displayLarge: s(48, c.ink, height: 1.02),
    displayMedium: s(40, c.ink, height: 1.05),
    displaySmall: s(34, c.ink, height: 1.1),
    headlineLarge: s(34, c.ink, height: 1.1),
    headlineMedium: s(27, c.ink, height: 1.15),
    headlineSmall: s(24, c.ink, height: 1.2),
    titleLarge: s(20, c.ink, height: 1.2),
    titleMedium: s(17, c.ink),
    titleSmall: s(15, c.ink),
    bodyLarge: s(17, c.body, height: 1.55),
    bodyMedium: s(15, c.body, height: 1.5),
    bodySmall: s(13, c.muted),
    labelLarge: s(15, c.ink).copyWith(fontFamily: JuneFonts.sans),
    labelMedium: s(13, c.muted).copyWith(fontFamily: JuneFonts.sans),
    labelSmall: s(12, c.muted).copyWith(fontFamily: JuneFonts.sans),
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
    fontFamily: JuneFonts.serif,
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
