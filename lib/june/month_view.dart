/// month_view.dart
///
/// The month on clear paper: Monday-first weekday heads and a compact grid
/// of day numbers, sized like a printed wall calendar. No cell borders.

import 'package:flutter/material.dart';

import '../models.dart';
import 'calendar_math.dart';
import 'controls.dart';
import 'theme.dart';
import 'tokens.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

class JuneMonthView extends StatelessWidget {
  final DateTime month;
  final DateTime selected;
  final DateTime today;
  final Map<DateTime, List<CalendarEvent>> events;
  final ValueChanged<DateTime> onSelect;
  final double rowHeight;
  // The date picker's size: smaller marks, no event dots.
  final bool compact;

  const JuneMonthView({
    super.key,
    required this.month,
    required this.selected,
    required this.today,
    required this.events,
    required this.onSelect,
    this.rowHeight = 48,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = monthGrid(month);
    final rows = days.length ~/ 7;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (final w in _weekdays)
              Expanded(
                child: Center(
                  child: Text(
                    w,
                    key: const ValueKey('weekday-head'),
                    style: theme.textTheme.labelMedium,
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: compact ? 6 : 18),
        for (var r = 0; r < rows; r++)
          SizedBox(
            height: rowHeight,
            child: Row(
              children: [
                for (final d in days.sublist(r * 7, r * 7 + 7))
                  Expanded(
                    child: _DayCell(
                      date: d,
                      inMonth: d.month == month.month,
                      isToday: sameDay(d, today),
                      isSelected: sameDay(d, selected),
                      hasEvents: (events[d] ?? const []).any(
                        (e) => !e.isHidden,
                      ),
                      compact: compact,
                      onTap: () => onSelect(d),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  final DateTime date;
  final bool inMonth;
  final bool isToday;
  final bool isSelected;
  final bool hasEvents;
  final bool compact;
  final VoidCallback onTap;

  const _DayCell({
    required this.date,
    required this.inMonth,
    required this.isToday,
    required this.isSelected,
    required this.hasEvents,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final c = juneOf(context);
    final still = MediaQuery.disableAnimationsOf(context);
    final size = compact ? 28.0 : 34.0;

    return JuneTouch(
      onTap: onTap,
      selected: isSelected,
      builder: (context, s) {
        final Color ink;
        if (isSelected) {
          ink = c.paper;
        } else if (!inMonth) {
          ink = c.rule;
        } else if (s.hover || isToday) {
          ink = c.accentDeep;
        } else {
          ink = c.ink;
        }

        // The mark is a circle: June draws a station or vertex as one.
        final mark = Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isSelected ? c.accent : Colors.transparent,
            border: isToday && !isSelected
                ? Border.all(color: c.accent, width: 1.5)
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            '${date.day}',
            style: (compact ? text.bodyMedium : text.bodyLarge)!.copyWith(
              color: ink,
              fontFeatures: juneTabular,
              height: 1,
            ),
          ),
        );

        return AnimatedSlide(
          offset: Offset(0, s.down ? 0.02 : (s.hover && !still ? -0.04 : 0)),
          duration: const Duration(milliseconds: 280),
          curve: juneSpring,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              mark,
              if (!compact) ...[
                const SizedBox(height: 4),
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: hasEvents && inMonth ? c.muted : Colors.transparent,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
