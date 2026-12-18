/// plate.dart
///
/// The month's picture. Plates are made at 1:2 (800 by 1600) to match the
/// slot exactly, so the picture fills it edge to edge as a framed print.
/// Slightly dimmed at night.

import 'dart:io';

import 'package:flutter/material.dart';

import 'tokens.dart';

class JunePlate extends StatelessWidget {
  final File? file;
  const JunePlate({super.key, required this.file});

  @override
  Widget build(BuildContext context) {
    final f = file;
    if (f == null || !f.existsSync()) return const SizedBox.shrink();

    final dark = Theme.of(context).brightness == Brightness.dark;
    final still = MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      tween: Tween(end: dark ? 0.88 : 1.0),
      duration: const Duration(milliseconds: 600),
      curve: juneCalm,
      builder: (context, k, child) => ColorFiltered(
        colorFilter: ColorFilter.matrix([
          k, 0, 0, 0, 0, //
          0, k, 0, 0, 0, //
          0, 0, k, 0, 0, //
          0, 0, 0, 1, 0, //
        ]),
        child: child,
      ),
      child: AnimatedSwitcher(
        duration: still ? Duration.zero : juneFade,
        child: Image.file(
          f,
          key: ValueKey(f.path),
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}
