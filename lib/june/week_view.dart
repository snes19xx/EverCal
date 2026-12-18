/// week_view.dart
///
/// Monday-first week with an hour grid. Hairline hour rules, flat tinted
/// blocks, the current time as an accent line.

import 'package:flutter/material.dart';

import '../models.dart';
import 'calendar_math.dart';
import 'theme.dart';
import 'tokens.dart';

const _short = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const double _hourHeight = 60;
const double _timeCol = 56;

class JuneWeekView extends StatelessWidget {
  final DateTime anyDayInWeek;
  final DateTime selected;
  final DateTime today;
  final Map<DateTime, List<CalendarEvent>> events;
  final ValueChanged<DateTime> onSelect;
  final ScrollController scroll;

  const JuneWeekView({
    super.key,
    required this.anyDayInWeek,
    required this.selected,
    required this.today,
    required this.events,
    required this.onSelect,
    required this.scroll,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = juneOf(context);
    final start = weekStart(anyDayInWeek);
    final days = [
      for (var i = 0; i < 7; i++)
        DateTime(start.year, start.month, start.day + i),
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: _timeCol, bottom: 12),
          child: Row(
            children: [
              for (final d in days) Expanded(child: _head(context, d)),
            ],
          ),
        ),
        if (days.any((d) => _allDay(d).isNotEmpty))
          Padding(
            padding: const EdgeInsets.only(left: _timeCol, bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final d in days)
                  Expanded(
                    child: Column(
                      children: [
                        for (final e in _allDay(d)) _allDayChip(context, e),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        Container(height: 1, color: c.rule),
        Expanded(
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(
              context,
            ).copyWith(scrollbars: false),
            child: SingleChildScrollView(
              controller: scroll,
              child: SizedBox(
                height: 24 * _hourHeight,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: _timeCol,
                      child: Column(
                        children: [
                          for (var h = 0; h < 24; h++)
                            SizedBox(
                              height: _hourHeight,
                              child: Align(
                                alignment: Alignment.topLeft,
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    _hourLabel(h),
                                    style: theme.textTheme.labelSmall!.copyWith(
                                      fontFeatures: juneTabular,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final colW = box.maxWidth / 7;
                          return Stack(
                            children: [
                              for (var h = 1; h < 24; h++)
                                Positioned(
                                  top: h * _hourHeight,
                                  left: 0,
                                  right: 0,
                                  child: Container(
                                    height: 1,
                                    color: c.rule.withValues(alpha: 0.5),
                                  ),
                                ),
                              for (var i = 0; i < 7; i++)
                                ..._blocks(context, days[i], i * colW, colW),
                              if (days.any((d) => sameDay(d, today)))
                                _nowLine(c, days, colW),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _head(BuildContext context, DateTime d) {
    final theme = Theme.of(context);
    final c = juneOf(context);
    final isSel = sameDay(d, selected);
    final isToday = sameDay(d, today);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => onSelect(d),
        child: Center(
          child: Container(
            padding: const EdgeInsets.only(bottom: 3),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: isSel ? c.accent : Colors.transparent,
                  width: 1.5,
                ),
              ),
            ),
            child: Text(
              '${_short[d.weekday - 1]} ${d.day}',
              key: const ValueKey('week-head'),
              style: theme.textTheme.labelLarge!.copyWith(
                color: isToday ? c.accentDeep : (isSel ? c.ink : c.muted),
                fontFeatures: juneTabular,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Lanes as before: each event goes in the first lane whose last event has
  // ended, and the day's width is shared by however many lanes it needed.
  List<Widget> _blocks(
    BuildContext context,
    DateTime day,
    double left,
    double width,
  ) {
    final theme = Theme.of(context);
    final c = juneOf(context);
    final list =
        (events[day] ?? const <CalendarEvent>[])
            .where((e) => !e.isHidden && !isAllDay(e))
            .toList()
          ..sort((a, b) => a.startTime.compareTo(b.startTime));
    if (list.isEmpty) return const [];

    final lanes = <List<CalendarEvent>>[];
    for (final e in list) {
      final lane = lanes.where((l) => !e.startTime.isBefore(l.last.endTime));
      if (lane.isNotEmpty) {
        lane.first.add(e);
      } else {
        lanes.add([e]);
      }
    }

    final laneW = width / lanes.length;
    final out = <Widget>[];
    for (var li = 0; li < lanes.length; li++) {
      for (final e in lanes[li]) {
        final start = e.startTime.hour + e.startTime.minute / 60;
        final end = sameDay(e.endTime, e.startTime)
            ? e.endTime.hour + e.endTime.minute / 60
            : 24.0;
        final h = ((end - start).clamp(0.25, 24.0)) * _hourHeight;
        final st = eventStyle(context, e.title);
        out.add(
          Positioned(
            key: ValueKey('block-${e.id}'),
            top: start * _hourHeight + 1,
            left: left + li * laneW + 2,
            width: laneW - 4,
            height: h - 2,
            child: GestureDetector(
              onTap: () => onSelect(day),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: Container(
                  clipBehavior: Clip.hardEdge,
                  padding: const EdgeInsets.fromLTRB(6, 3, 4, 2),
                  decoration: BoxDecoration(
                    color: st.fill,
                    border: Border.all(color: st.edge),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: Text(
                    e.title,
                    maxLines: h < 40 ? 1 : 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium!.copyWith(
                      color: st.text,
                      height: 1.25,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }
    }
    return out;
  }

  List<CalendarEvent> _allDay(DateTime d) =>
      (events[d] ?? const <CalendarEvent>[])
          .where((e) => !e.isHidden && isAllDay(e))
          .toList();

  Widget _allDayChip(BuildContext context, CalendarEvent e) {
    final st = eventStyle(context, e.title);
    return Container(
      key: ValueKey('allday-${e.id}'),
      margin: const EdgeInsets.fromLTRB(2, 0, 2, 3),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      width: double.infinity,
      decoration: BoxDecoration(
        color: st.fill,
        border: Border.all(color: st.edge),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(
        e.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(
          context,
        ).textTheme.labelMedium!.copyWith(color: st.text),
      ),
    );
  }

  Widget _nowLine(JuneColors c, List<DateTime> days, double colW) {
    final now = DateTime.now();
    final i = days.indexWhere((d) => sameDay(d, today));
    final top = (now.hour + now.minute / 60) * _hourHeight;
    return Positioned(
      top: top,
      left: i * colW,
      width: colW,
      child: Container(height: 1.5, color: c.accent),
    );
  }

  String _hourLabel(int h) {
    if (h == 0) return '12 am';
    if (h == 12) return '12 pm';
    return h > 12 ? '${h - 12} pm' : '$h am';
  }
}
