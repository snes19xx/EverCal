/// header.dart
///
/// The month title, and the quiet bar of view, navigation and panel controls.

import 'package:flutter/material.dart';

import '../models.dart';
import '../utils.dart';
import 'controls.dart';
import 'icons.dart';
import 'theme.dart';
import 'tokens.dart';

class JuneHeader extends StatelessWidget {
  final DateTime month;
  final CalendarViewMode mode;
  final bool dayColumnOpen;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onToday;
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
    required this.onToday,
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
              JuneTextButton(
                label: 'Month',
                active: isMonth,
                onTap: isMonth ? null : onToggleMode,
              ),
              JuneTextButton(
                label: 'Week',
                active: !isMonth,
                onTap: isMonth ? onToggleMode : null,
              ),
            ]),
            const SizedBox(width: 28),
            _group([
              JuneTextButton(
                label: 'Previous',
                glyph: JuneGlyph.chevronLeft,
                onTap: onPrev,
              ),
              JuneTextButton(label: 'Today', onTap: onToday),
              JuneTextButton(
                label: 'Next',
                glyph: JuneGlyph.chevronRight,
                onTap: onNext,
              ),
            ], gap: 18),
            const SizedBox(width: 28),
            _group([
              JuneTextButton(
                label: 'Day',
                active: dayColumnOpen,
                onTap: onToggleDay,
              ),
              JuneTextButton(label: 'Add', onTap: onAdd),
              JuneTextButton(label: 'Settings', onTap: onSettings),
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
          Text(
            fmtMonth.format(month),
            style: theme.textTheme.displayMedium,
            strutStyle: juneStrut(theme.textTheme.displayMedium!),
          ),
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
