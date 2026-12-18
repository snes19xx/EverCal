/// day_column.dart
///
/// The selected day on clear paper: weekday, date, the weather as one
/// sentence, then that day's events. Collapsing it is handled by the layout.

import 'package:flutter/material.dart';

import '../models.dart';
import '../services/weather.dart';
import '../utils.dart';
import 'calendar_math.dart';
import 'icons.dart';
import 'theme.dart';
import 'tokens.dart';

const _weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

class JuneDayColumn extends StatelessWidget {
  final DateTime date;
  final DateTime today;
  final List<CalendarEvent> events;
  final WeatherReport? weather;
  final WeatherUnit unit;
  final VoidCallback onCollapse;
  final void Function(CalendarEvent) onDelete;

  const JuneDayColumn({
    super.key,
    required this.date,
    required this.today,
    required this.events,
    required this.weather,
    required this.unit,
    required this.onCollapse,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = juneOf(context);
    final day = weather?.forDate(date, today);
    final shown = events.where((e) => !e.isHidden).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: _TextLink(label: 'Close', onTap: onCollapse),
        ),
        const SizedBox(height: 8),
        Text(
          _weekdayNames[date.weekday - 1],
          style: theme.textTheme.headlineSmall,
        ),
        Text(
          '${date.day}',
          style: theme.textTheme.displayLarge!.copyWith(
            fontFeatures: juneTabular,
          ),
        ),
        if (day != null) ...[
          const SizedBox(height: 8),
          Text(
            weatherSentence(day, unit),
            style: TextStyle(
              fontFamily: JuneFonts.italic,
              fontStyle: FontStyle.italic,
              fontSize: 16,
              color: c.muted,
            ),
          ),
        ],
        const SizedBox(height: 20),
        Container(height: 1, color: c.rule),
        const SizedBox(height: 12),
        Expanded(
          child: shown.isEmpty
              ? Text(
                  'Nothing on this day',
                  style: TextStyle(
                    fontFamily: JuneFonts.italic,
                    fontStyle: FontStyle.italic,
                    fontSize: 15,
                    color: c.muted,
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (_, i) => _EventRow(
                    event: shown[i],
                    onDelete: () => onDelete(shown[i]),
                  ),
                ),
        ),
      ],
    );
  }
}

class _EventRow extends StatefulWidget {
  final CalendarEvent event;
  final VoidCallback onDelete;
  const _EventRow({required this.event, required this.onDelete});

  @override
  State<_EventRow> createState() => _EventRowState();
}

class _EventRowState extends State<_EventRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = juneOf(context);
    final e = widget.event;

    final st = eventStyle(context, e.title);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _open = !_open),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 9, 10, 10),
          decoration: BoxDecoration(
            color: st.fill,
            border: Border.all(color: st.edge),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAllDay(e)
                          ? 'All day'
                          : '${fmtTime.format(e.startTime)} to ${fmtTime.format(e.endTime)}',
                      style: theme.textTheme.labelMedium!.copyWith(
                        fontFeatures: juneTabular,
                        color: st.text.withValues(alpha: 0.75),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      e.title,
                      style: theme.textTheme.titleMedium!.copyWith(
                        color: st.text,
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: juneCalm,
                      alignment: Alignment.topLeft,
                      child: !_open
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (e.location != null)
                                    Text(
                                      e.location!,
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  if (e.description != null)
                                    Text(
                                      e.description!,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  const SizedBox(height: 6),
                                  _TextLink(
                                    label: 'Delete',
                                    color: c.alert,
                                    onTap: widget.onDelete,
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 8, top: 14),
                // June's disclosure: a plus, or a true minus once open.
                child: JuneIcon(
                  _open ? JuneGlyph.minus : JuneGlyph.plus,
                  size: 14,
                  color: st.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TextLink extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final Color? color;
  const _TextLink({required this.label, required this.onTap, this.color});

  @override
  State<_TextLink> createState() => _TextLinkState();
}

class _TextLinkState extends State<_TextLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = juneOf(context);
    final colour = widget.color ?? (_hover ? c.accentDeep : c.muted);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Text(
          widget.label,
          style: theme.textTheme.labelLarge!.copyWith(
            color: colour,
            decoration: _hover ? TextDecoration.underline : null,
            decorationColor: colour,
          ),
        ),
      ),
    );
  }
}
