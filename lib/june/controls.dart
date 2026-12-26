/// controls.dart
///
/// June's buttons: text button, boiling button, segmented control and the
/// spring lift for tiles.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'icons.dart';
import 'theme.dart';
import 'tokens.dart';

typedef TouchState = ({bool hover, bool focus, bool down});

// Pointer, keyboard and screen reader behaviour shared by every control.
class JuneTouch extends StatefulWidget {
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool? selected;
  final Widget Function(BuildContext context, TouchState s) builder;

  const JuneTouch({
    super.key,
    required this.onTap,
    required this.builder,
    this.semanticLabel,
    this.selected,
  });

  @override
  State<JuneTouch> createState() => _JuneTouchState();
}

class _JuneTouchState extends State<JuneTouch> {
  bool _hover = false;
  bool _focus = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    // FocusableActionDetector drops hover after a touch, so I track it here.
    return MouseRegion(
      cursor: on ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: FocusableActionDetector(
        enabled: on,
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => widget.onTap?.call(),
          ),
        },
        child: Semantics(
          button: true,
          enabled: on,
          selected: widget.selected,
          label: widget.semanticLabel,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            onTapDown: on ? (_) => setState(() => _down = true) : null,
            onTapUp: on ? (_) => setState(() => _down = false) : null,
            onTapCancel: on ? () => setState(() => _down = false) : null,
            child: CustomPaint(
              foregroundPainter: _focus
                  ? JuneRing(juneOf(context).accent)
                  : null,
              child: widget.builder(context, (
                hover: on && _hover,
                focus: on && _focus,
                down: on && _down,
              )),
            ),
          ),
        ),
      ),
    );
  }
}

// The accent ring set 4 px out: keyboard focus, or the chosen picture.
class JuneRing extends CustomPainter {
  final Color color;
  const JuneRing(this.color);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    RRect.fromRectAndRadius(
      (Offset.zero & size).inflate(4),
      const Radius.circular(5),
    ),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2,
  );

  @override
  bool shouldRepaint(JuneRing old) => old.color != color;
}

// Muted text, accent underline only when active. With a glyph it draws the
// icon and keeps the label for screen readers.
class JuneTextButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool active;
  final JuneGlyph? glyph;
  final Color? colour;

  const JuneTextButton({
    super.key,
    required this.label,
    required this.onTap,
    this.active = false,
    this.glyph,
    this.colour,
  });

  @override
  Widget build(BuildContext context) {
    final c = juneOf(context);
    return JuneTouch(
      onTap: onTap,
      selected: active ? true : null,
      builder: (context, s) {
        final Color ink;
        if (active) {
          ink = c.ink;
        } else if (onTap == null) {
          ink = c.rule;
        } else {
          ink = colour ?? (s.hover ? c.accentDeep : c.muted);
        }
        return Transform.translate(
          offset: Offset(0, s.down ? 1 : 0),
          child: Container(
            padding: const EdgeInsets.only(bottom: 3),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: active ? c.accent : Colors.transparent,
                ),
              ),
            ),
            child: glyph != null
                ? JuneIcon(glyph!, size: 18, color: ink, semanticLabel: label)
                : Text(
                    label,
                    style: Theme.of(
                      context,
                    ).textTheme.labelLarge!.copyWith(color: ink),
                  ),
          ),
        );
      },
    );
  }
}

class JuneBoilButton extends StatelessWidget {
  final String label;
  final JuneGlyph? glyph;
  final VoidCallback? onTap;
  final Color? colour;

  const JuneBoilButton({
    super.key,
    required this.label,
    required this.onTap,
    this.glyph,
    this.colour,
  });

  @override
  Widget build(BuildContext context) {
    final c = juneOf(context);
    final ink = onTap == null ? c.rule : c.ink;
    return JuneTouch(
      onTap: onTap,
      builder: (context, s) {
        final lit = s.hover || s.focus;
        return Transform.translate(
          offset: Offset(0, s.down ? 1 : 0),
          child: _Boil(
            lit: lit,
            down: s.down,
            colour: colour ?? c.accent,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (glyph != null) ...[
                    JuneIcon(glyph!, size: 18, color: ink),
                    const SizedBox(width: 7),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: Theme.of(
                        context,
                      ).textTheme.labelLarge!.copyWith(color: ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Boil extends StatefulWidget {
  final bool lit;
  final bool down;
  final Color colour;
  final Widget child;

  const _Boil({
    required this.lit,
    required this.down,
    required this.colour,
    required this.child,
  });

  @override
  State<_Boil> createState() => _BoilState();
}

class _BoilState extends State<_Boil> {
  Timer? _timer;
  int _frame = 0;

  void _sync() {
    final run = widget.lit && !MediaQuery.disableAnimationsOf(context);
    if (run == (_timer != null)) return;
    _timer?.cancel();
    _timer = null;
    _frame = 0;
    if (run) {
      _timer = Timer.periodic(
        const Duration(milliseconds: 360),
        (_) => setState(() => _frame = (_frame + 1) % 3),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_Boil old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final running = _timer != null;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: running ? 1 : 0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 300),
      curve: juneCalm,
      child: widget.child,
      builder: (context, k, child) => CustomPaint(
        painter: BoilPainter(
          border: widget.lit ? widget.colour : juneOf(context).rule,
          tint: widget.colour.withValues(alpha: widget.down ? 0.38 : 0.16),
          sweep: k,
          frame: running ? _frame : null,
        ),
        child: child,
      ),
    );
  }
}

// Walks the box and pushes the line in and out by a slow wave, up to 1.8 px.
Path boilOutline(Rect box, int frame) {
  final rng = math.Random(frame * 97 + 11);
  final edge =
      (Path()..addRRect(RRect.fromRectAndRadius(box, const Radius.circular(3))))
          .computeMetrics()
          .first;
  // Whole waves, so the ends meet.
  final n = math.max(3, (edge.length / 40).round());
  final waves = [
    for (final k in [n - 1, n, n + 2]) (k, rng.nextDouble() * 2 * math.pi),
  ];
  final pts = <Offset>[];
  for (var d = 0.0; d < edge.length; d += 1.5) {
    final t = edge.getTangentForOffset(d)!;
    var push = 0.0;
    for (final (k, phase) in waves) {
      push += math.sin(2 * math.pi * k * d / edge.length + phase) * 0.6;
    }
    pts.add(t.position + Offset(-t.vector.dy, t.vector.dx) * push);
  }
  return Path()..addPolygon(pts, true);
}

class BoilPainter extends CustomPainter {
  final Color border;
  final Color tint;
  // Share of the width the tint has covered, from the left.
  final double sweep;
  // Which of the three distortions to draw; null is the crisp box.
  final int? frame;

  const BoilPainter({
    required this.border,
    required this.tint,
    required this.sweep,
    required this.frame,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(0.5);
    final outline = frame == null
        ? (Path()
            ..addRRect(RRect.fromRectAndRadius(box, const Radius.circular(2))))
        : boilOutline(box, frame!);
    if (sweep > 0) {
      canvas.save();
      canvas.clipRect(
        Rect.fromLTRB(-3, -3, (size.width + 3) * sweep, size.height + 3),
      );
      canvas.drawPath(outline, Paint()..color = tint);
      canvas.restore();
    }
    canvas.drawPath(
      outline,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = frame == null ? 1 : 1.6
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(BoilPainter old) =>
      old.border != border ||
      old.tint != tint ||
      old.sweep != sweep ||
      old.frame != frame;
}

class JuneSegmented<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;

  const JuneSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = juneOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, (v, label)) in options.indexed)
          JuneTouch(
            onTap: v == value ? null : () => onChanged(v),
            selected: v == value,
            builder: (context, s) => CustomPaint(
              painter: _SegmentPainter(
                first: i == 0,
                last: i == options.length - 1,
                selected: v == value,
                border: v == value ? c.ink : c.rule,
                tint: c.ink.withValues(alpha: 0.05),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 6,
                ),
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge!.copyWith(
                    color: v == value
                        ? c.ink
                        : (s.hover ? c.accentDeep : c.muted),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SegmentPainter extends CustomPainter {
  final bool first;
  final bool last;
  final bool selected;
  final Color border;
  final Color tint;

  const _SegmentPainter({
    required this.first,
    required this.last,
    required this.selected,
    required this.border,
    required this.tint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = border
      ..style = PaintingStyle.stroke;
    // Neighbours share one border, so later segments start 1 px early.
    final r = Rect.fromLTRB(
      first ? 0.5 : -0.5,
      0.5,
      size.width - 0.5,
      size.height - 0.5,
    );
    const round = Radius.circular(4);
    final box = RRect.fromRectAndCorners(
      r,
      topLeft: first ? round : Radius.zero,
      bottomLeft: first ? round : Radius.zero,
      topRight: last ? round : Radius.zero,
      bottomRight: last ? round : Radius.zero,
    );
    if (selected) {
      canvas.drawRRect(box, Paint()..color = tint);
      canvas.drawRRect(box, line);
      return;
    }
    canvas.save();
    // The left edge belongs to the segment before, which may be selected.
    if (!first) {
      canvas.clipRect(Rect.fromLTRB(0, 0, size.width, size.height));
    }
    canvas.drawRRect(box, line);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SegmentPainter old) =>
      old.first != first ||
      old.last != last ||
      old.selected != selected ||
      old.border != border ||
      old.tint != tint;
}

class JunePress extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double lift;
  final String? semanticLabel;
  final bool? selected;

  const JunePress({
    super.key,
    required this.child,
    required this.onTap,
    this.lift = 3,
    this.semanticLabel,
    this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return JuneTouch(
      onTap: onTap,
      semanticLabel: semanticLabel,
      selected: selected,
      builder: (context, s) => TweenAnimationBuilder<double>(
        tween: Tween(end: still ? 0 : (s.down ? 1 : (s.hover ? -lift : 0))),
        duration: still ? Duration.zero : const Duration(milliseconds: 280),
        curve: juneSpring,
        child: child,
        builder: (context, y, child) =>
            Transform.translate(offset: Offset(0, y), child: child),
      ),
    );
  }
}
