/// header.dart
///
/// Month title on the left; view, navigation and panel controls on the right.

import 'package:flutter/material.dart';

import '../models.dart';
import '../utils.dart';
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
    final theme = Theme.of(context);
    final c = juneOf(context);
    final isMonth = mode == CalendarViewMode.month;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      runSpacing: 12,
      spacing: 24,
      children: [
        Row(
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
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Wrap(
            spacing: 28,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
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
              _group([
                HeaderLink('\u2039', onTap: onPrev, big: true),
                HeaderLink('\u203A', onTap: onNext, big: true),
              ], gap: 18),
              _group([
                HeaderLink('Day', active: dayColumnOpen, onTap: onToggleDay),
                HeaderLink('Add', onTap: onAdd),
                HeaderLink('Settings', onTap: onSettings),
              ]),
            ],
          ),
        ),
      ],
    );
  }
}

// June's text button: muted text, an accent underline only when active.
class HeaderLink extends StatefulWidget {
  final String label;
  final bool active;
  final bool big;
  final VoidCallback? onTap;

  const HeaderLink(
    this.label, {
    super.key,
    this.active = false,
    this.big = false,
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
          child: Text(
            widget.label,
            style: theme.textTheme.labelLarge!.copyWith(
              color: colour,
              fontSize: widget.big ? 22 : null,
              height: widget.big ? 1 : null,
            ),
          ),
        ),
      ),
    );
  }
}
