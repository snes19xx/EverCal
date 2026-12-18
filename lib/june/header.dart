/// header.dart
///
/// The month title, and the quiet bar of view, navigation and panel controls.

import 'package:flutter/material.dart';

import '../models.dart';
import '../utils.dart';
import 'icons.dart';
import 'theme.dart';
import 'tokens.dart';

class JuneHeader extends StatelessWidget {
  final DateTime month;
  final CalendarViewMode mode;
  final bool dayColumnOpen;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onToggleMode;
  final VoidCallback onToggleDay;
  final VoidCallback onAdd;
  final VoidCallback onSettings;

  const JuneHeader({
    super.key,
    required this.month,
    required this.mode,
    required this.dayColumnOpen,
    required this.onPrev,
    required this.onNext,
    required this.onToggleMode,
    required this.onToggleDay,
    required this.onAdd,
    required this.onSettings,
  });

  Widget _group(List<Widget> items, {double gap = 14}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) SizedBox(width: gap),
        items[i],
      ],
    ],
  );

  @override
  Widget build(BuildContext context) {
    final isMonth = mode == CalendarViewMode.month;

    // One line; on a narrow window it scales down rather than wrapping.
    return Align(
      alignment: Alignment.centerRight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _group([
              HeaderLink(
                'Month',
                active: isMonth,
                onTap: isMonth ? null : onToggleMode,
              ),
              HeaderLink(
                'Week',
                active: !isMonth,
                onTap: isMonth ? onToggleMode : null,
              ),
            ]),
            const SizedBox(width: 28),
            _group([
              HeaderLink(
                'Previous',
                glyph: JuneGlyph.chevronLeft,
                onTap: onPrev,
              ),
              HeaderLink('Next', glyph: JuneGlyph.chevronRight, onTap: onNext),
            ], gap: 18),
            const SizedBox(width: 28),
            _group([
              HeaderLink('Day', active: dayColumnOpen, onTap: onToggleDay),
              HeaderLink('Add', onTap: onAdd),
              HeaderLink('Settings', onTap: onSettings),
            ]),
          ],
        ),
      ),
    );
  }
}

class JuneTitle extends StatelessWidget {
  final DateTime month;
  const JuneTitle({super.key, required this.month});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = juneOf(context);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(fmtMonth.format(month), style: theme.textTheme.displayMedium),
          const SizedBox(width: 12),
          Text(
            fmtYear.format(month),
            style: TextStyle(
              fontFamily: JuneFonts.italic,
              fontStyle: FontStyle.italic,
              fontSize: 20,
              color: c.muted,
            ),
          ),
        ],
      ),
    );
  }
}

// June's text button: muted text, an accent underline only when active.
// With a glyph it draws the icon instead and keeps the label for screen readers.
class HeaderLink extends StatefulWidget {
  final String label;
  final bool active;
  final JuneGlyph? glyph;
  final VoidCallback? onTap;

  const HeaderLink(
    this.label, {
    super.key,
    this.active = false,
    this.glyph,
    this.onTap,
  });

  @override
  State<HeaderLink> createState() => _HeaderLinkState();
}

class _HeaderLinkState extends State<HeaderLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = juneOf(context);
    final colour = widget.active
        ? c.ink
        : (_hover && widget.onTap != null ? c.accentDeep : c.muted);

    return MouseRegion(
      cursor: widget.onTap == null
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.only(bottom: 3),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: widget.active ? c.accent : Colors.transparent,
                width: 1,
              ),
            ),
          ),
          child: widget.glyph != null
              ? JuneIcon(
                  widget.glyph!,
                  size: 18,
                  color: colour,
                  semanticLabel: widget.label,
                )
              : Text(
                  widget.label,
                  style: theme.textTheme.labelLarge!.copyWith(color: colour),
                ),
        ),
      ),
    );
  }
}
