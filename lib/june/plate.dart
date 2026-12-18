/// plate.dart
///
/// The month's picture, shown whole and never cropped: set smaller on a panel
/// of its own paper colour, like a print mounted on a page. Dimmed at night
/// so a cream print doesn't glare on the slate page.

import 'dart:io';

import 'package:flutter/material.dart';

import 'tokens.dart';

class JunePlate extends StatelessWidget {
  final File? file;
  // The plate's own paper, sampled from its corners; null falls back to the
  // page paper.
  final Color? paper;

  const JunePlate({super.key, required this.file, this.paper});

  @override
  Widget build(BuildContext context) {
    final f = file;
    if (f == null || !f.existsSync()) return const SizedBox.shrink();

    final dark = Theme.of(context).brightness == Brightness.dark;
    final ground = paper ?? Theme.of(context).scaffoldBackgroundColor;
    final still = MediaQuery.disableAnimationsOf(context);

    final image = Image.file(
      f,
      key: ValueKey(f.path),
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );

    return TweenAnimationBuilder<double>(
      tween: Tween(end: dark ? 0.75 : 1.0),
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
      child: ColoredBox(
        key: const ValueKey('plate-paper'),
        color: ground,
        child: LayoutBuilder(
          builder: (context, box) => Padding(
            padding: EdgeInsets.symmetric(
              horizontal: box.maxWidth * 0.1,
              vertical: box.maxHeight * 0.1,
            ),
            child: Center(
              child: AnimatedSwitcher(
                duration: still ? Duration.zero : juneFade,
                child: image,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
