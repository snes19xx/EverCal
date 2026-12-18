/// plate.dart
///
/// The month's picture. Cover-fit, nothing drawn on it, dimmed at night so a
/// cream print doesn't glare on the slate page.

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
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return LayoutBuilder(
      builder: (context, box) {
        final image = Image.file(
          f,
          key: ValueKey(f.path),
          fit: BoxFit.cover,
          width: box.maxWidth,
          height: box.maxHeight,
          gaplessPlayback: true,
          cacheWidth: box.maxWidth.isFinite
              ? (box.maxWidth * dpr).round()
              : null,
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
          child: AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : juneFade,
            child: image,
          ),
        );
      },
    );
  }
}
