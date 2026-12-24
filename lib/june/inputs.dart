/// inputs.dart
///
/// Text entry on an ink underline, and a typed time with steppers.

import 'package:flutter/material.dart';

import 'controls.dart';
import 'icons.dart';
import 'theme.dart';
import 'tokens.dart';

class JuneField extends StatelessWidget {
  final TextEditingController controller;
  final String? placeholder;
  final TextStyle? style;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final int? maxLines;

  const JuneField({
    super.key,
    required this.controller,
    this.placeholder,
    this.style,
    this.focusNode,
    this.onSubmitted,
    this.autofocus = false,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    final c = juneOf(context);
    final text = Theme.of(context).textTheme.bodyLarge!.copyWith(color: c.ink);
    UnderlineInputBorder line(double w) => UnderlineInputBorder(
      borderRadius: BorderRadius.zero,
      borderSide: BorderSide(color: c.ink, width: w),
    );
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      minLines: 1,
      maxLines: maxLines,
      style: text.merge(style),
      cursorColor: c.accent,
      cursorWidth: 1.5,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 6),
        hintText: placeholder,
        hintStyle: text.copyWith(color: c.muted),
        enabledBorder: line(1),
        focusedBorder: line(2),
      ),
    );
  }
}

// Reads 9:05, 0905, 905 and a bare hour; null when it isn't a time.
TimeOfDay? parseTime(String s) {
  final m = RegExp(r'^(\d{1,2})(?::?(\d{2}))?$').firstMatch(s.trim());
  if (m == null) return null;
  final h = int.parse(m[1]!);
  final min = int.parse(m[2] ?? '0');
  return h < 24 && min < 60 ? TimeOfDay(hour: h, minute: min) : null;
}

String timeText(TimeOfDay t) =>
    '${'${t.hour}'.padLeft(2, '0')}:${'${t.minute}'.padLeft(2, '0')}';

class JuneTimeField extends StatefulWidget {
  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onChanged;

  const JuneTimeField({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  State<JuneTimeField> createState() => _JuneTimeFieldState();
}

class _JuneTimeFieldState extends State<JuneTimeField> {
  late final _text = TextEditingController(text: timeText(widget.value));
  late final _focus = FocusNode()..addListener(_onFocus);

  @override
  void didUpdateWidget(JuneTimeField old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _text.text = timeText(widget.value);
  }

  @override
  void dispose() {
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (!_focus.hasFocus) _commit(parseTime(_text.text) ?? widget.value);
  }

  void _commit(TimeOfDay t) {
    _text.text = timeText(t);
    if (t != widget.value) widget.onChanged(t);
  }

  void _step(int minutes) {
    final t = parseTime(_text.text) ?? widget.value;
    final m = (t.hour * 60 + t.minute + minutes) % (24 * 60);
    _commit(TimeOfDay(hour: m ~/ 60, minute: m % 60));
  }

  Widget _stepper(String label, JuneGlyph glyph, int minutes) => RotatedBox(
    quarterTurns: 1,
    child: JuneTouch(
      onTap: () => _step(minutes),
      semanticLabel: label,
      builder: (context, s) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 4),
        child: JuneIcon(
          glyph,
          size: 12,
          color: s.hover ? juneOf(context).accentDeep : juneOf(context).muted,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 60,
          child: JuneField(
            controller: _text,
            focusNode: _focus,
            onSubmitted: (s) => _commit(parseTime(s) ?? widget.value),
            style: const TextStyle(fontFamily: JuneFonts.mono),
          ),
        ),
        const SizedBox(width: 4),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Turned a quarter clockwise, these point up and down.
            _stepper('Later', JuneGlyph.chevronLeft, 15),
            _stepper('Earlier', JuneGlyph.chevronRight, -15),
          ],
        ),
      ],
    );
  }
}
