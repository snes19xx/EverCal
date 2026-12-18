/// month_view.dart
///
/// The month on clear paper: Monday-first weekday heads and an open grid of
/// day numbers, like a printed wall calendar. No cell borders.

import 'package:flutter/material.dart';

import '../models.dart';
import 'calendar_math.dart';
import 'theme.dart';
import 'tokens.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

class JuneMonthView extends StatelessWidget {
  final DateTime month;
  final DateTime selected;
  final DateTime today;
  final Map<DateTime, List<CalendarEvent>> events;
  final ValueChanged<DateTime> onSelect;

  const JuneMonthView({
    super.key,
    required this.month,
    required this.selected,
    required this.today,
    required this.events,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = juneOf(context);
    final days = monthGrid(month);
    final rows = days.length ~/ 7;

    return Column(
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
        const SizedBox(height: 12),
        Container(height: 1, color: c.rule),
        const SizedBox(height: 8),
        Expanded(
          child: Column(
            children: [
              for (var r = 0; r < rows; r++)
                Expanded(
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
                            onTap: () => onSelect(d),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DayCell extends StatefulWidget {
  final DateTime date;
  final bool inMonth;
  final bool isToday;
  final bool isSelected;
  final bool hasEvents;
  final VoidCallback onTap;

  const _DayCell({
    required this.date,
    required this.inMonth,
    required this.isToday,
    required this.isSelected,
    required this.hasEvents,
    required this.onTap,
  });

  @override
  State<_DayCell> createState() => _DayCellState();
}

class _DayCellState extends State<_DayCell> {
  bool _hover = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = juneOf(context);
    final still = MediaQuery.disableAnimationsOf(context);

    final Color ink;
    if (widget.isSelected) {
      ink = c.paper;
    } else if (!widget.inMonth) {
      ink = c.rule;
    } else if (_hover || widget.isToday) {
      ink = c.accentDeep;
    } else {
      ink = c.ink;
    }

    // The mark is a circle: June draws a station or vertex as one.
    final mark = Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: widget.isSelected ? c.accent : Colors.transparent,
        border: widget.isToday && !widget.isSelected
            ? Border.all(color: c.accent, width: 1.5)
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        '${widget.date.day}',
        style: theme.textTheme.bodyLarge!.copyWith(
          color: ink,
          fontFeatures: juneTabular,
          height: 1,
        ),
      ),
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedSlide(
          offset: Offset(0, _down ? 0.02 : (_hover && !still ? -0.04 : 0)),
          duration: const Duration(milliseconds: 280),
          curve: juneSpring,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              mark,
              const SizedBox(height: 4),
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.hasEvents && widget.inMonth
                      ? c.muted
                      : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
