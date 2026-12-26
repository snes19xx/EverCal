/// overlays.dart
///
/// Panels that rise over blurred paper, the yes or no question, and the
/// short note at the foot of the window.

import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import 'controls.dart';
import 'theme.dart';
import 'tokens.dart';

Future<T?> showJuneOverlay<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  double maxWidth = 460,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.transparent,
    transitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 300),
    pageBuilder: (context, _, _) => builder(context),
    transitionBuilder: (context, anim, _, child) {
      final c = juneOf(context);
      final k = juneCalm.transform(anim.value);
      return Stack(
        children: [
          // Taps fall through to the route's own barrier, which closes it.
          Positioned.fill(
            child: IgnorePointer(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 6 * k, sigmaY: 6 * k),
                child: ColoredBox(color: c.paper.withValues(alpha: 0.9 * k)),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Transform.translate(
                offset: Offset(0, 10 * (1 - k)),
                child: Opacity(
                  opacity: k,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: Material(
                      color: c.paper,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                        side: BorderSide(color: c.rule),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

// A sheet of paper over the whole window; Escape closes it.
Future<T?> showJunePage<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'Close',
  barrierColor: Colors.transparent,
  transitionDuration: MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 300),
  pageBuilder: (context, _, _) =>
      Material(color: juneOf(context).paper, child: builder(context)),
  transitionBuilder: (context, anim, _, child) => FadeTransition(
    opacity: anim.drive(CurveTween(curve: juneCalm)),
    child: child,
  ),
);

// Cancel closes the overlay with null.
class JuneActions extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color? colour;

  const JuneActions({
    super.key,
    required this.label,
    required this.onTap,
    this.colour,
  });

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.end,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: JuneTextButton(
          label: 'Cancel',
          onTap: () => Navigator.pop(context),
        ),
      ),
      const SizedBox(width: 20),
      JuneBoilButton(label: label, colour: colour, onTap: onTap),
    ],
  );
}

Future<bool> confirmJune(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final yes = await showJuneOverlay<bool>(
    context,
    maxWidth: 380,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 24),
        JuneActions(
          label: confirmLabel,
          colour: destructive ? juneOf(context).alert : null,
          onTap: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
  return yes ?? false;
}

OverlayEntry? _toast;

void _clearToast() {
  _toast?.remove();
  _toast = null;
}

void showJuneToast(BuildContext context, String text) {
  _clearToast();
  final entry = OverlayEntry(
    builder: (_) => _Toast(key: UniqueKey(), text: text, onDone: _clearToast),
  );
  _toast = entry;
  Overlay.of(context, rootOverlay: true).insert(entry);
}

class _Toast extends StatefulWidget {
  final String text;
  final VoidCallback onDone;
  const _Toast({super.key, required this.text, required this.onDone});

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  );
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timer != null) return;
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _fade.value = 1;
    } else {
      _fade.forward();
    }
    _timer = Timer(const Duration(seconds: 3), () async {
      if (!still) await _fade.reverse().orCancel.catchError((_) {});
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = juneOf(context);
    return Positioned(
      left: 0,
      right: 0,
      bottom: 24,
      child: IgnorePointer(
        child: FadeTransition(
          opacity: _fade,
          child: Center(
            child: Material(
              color: c.paper,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
                side: BorderSide(color: c.rule),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    widget.text,
                    style: TextStyle(
                      fontFamily: JuneFonts.italic,
                      fontStyle: FontStyle.italic,
                      fontSize: 15,
                      color: c.body,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
