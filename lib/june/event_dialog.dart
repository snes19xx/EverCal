/// event_dialog.dart
///
/// The new and edit event form, and the question asked before deleting a repeating one.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models.dart';
import '../services/ics.dart';
import 'calendar_math.dart';
import 'controls.dart';
import 'date_picker.dart';
import 'inputs.dart';
import 'overlays.dart';
import 'theme.dart';
import 'tokens.dart';

Future<CalendarEvent?> showEventDialog(
  BuildContext context, {
  required DateTime initialDate,
  CalendarEvent? editing,
  DateTime? now,
}) => showJuneOverlay<CalendarEvent>(
  context,
  maxWidth: 640,
  builder: (_) => _EventForm(
    day: initialDate,
    editing: editing,
    now: now ?? DateTime.now(),
  ),
);

class _EventForm extends StatefulWidget {
  final DateTime day;
  final CalendarEvent? editing;
  final DateTime now;
  const _EventForm({
    required this.day,
    required this.editing,
    required this.now,
  });

  @override
  State<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<_EventForm> {
  late final _title = TextEditingController(text: widget.editing?.title);
  late final _location = TextEditingController(text: widget.editing?.location);
  late final _description = TextEditingController(
    text: widget.editing?.description,
  );
  String? _freq;
  // Which of the two dates the month is setting.
  bool _pickingEnd = false;

  // While this is on, _start and _end are midnights and _end is the last day.
  // Saved events end at the midnight after it, as ICS has them.
  late bool _allDay = widget.editing != null && isAllDay(widget.editing!);
  late DateTime _start =
      widget.editing?.startTime ??
      DateTime(
        widget.day.year,
        widget.day.month,
        widget.day.day,
        widget.now.hour,
      );
  late DateTime _end = switch (widget.editing) {
    null => _shift(_start, 0, 60),
    final e => _allDay ? _shift(e.endTime, -1, 0) : e.endTime,
  };

  // Wall clock arithmetic, so a clock change can't move an event an hour.
  static DateTime _shift(DateTime t, int days, int minutes) =>
      DateTime(t.year, t.month, t.day + days, t.hour, t.minute + minutes);

  static DateTime _wall(DateTime t) =>
      DateTime.utc(t.year, t.month, t.day, t.hour, t.minute);

  bool get _backwards => _end.isBefore(_start);
  bool get _ready => _title.text.trim().isNotEmpty && !_backwards;

  @override
  void initState() {
    super.initState();
    _title.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _description.dispose();
    super.dispose();
  }

  void _setStart(DateTime t) => setState(() {
    final length = _wall(_end).difference(_wall(_start)).inMinutes;
    _start = t;
    if (length >= 0) _end = _shift(t, 0, length);
  });

  void _setEnd(DateTime t) => setState(() => _end = t);

  // Minutes into the first and last day, for when all day is turned off again.
  late int _startsAt = widget.now.hour * 60;
  late int _endsAt = _startsAt + 60;

  void _toggleAllDay() => setState(() {
    _allDay = !_allDay;
    if (_allDay) {
      // An event up to midnight doesn't reach into the next day.
      final last = _end.isAfter(_start) ? _shift(_end, 0, -1) : _end;
      final (first, until) = (_wall(_start), _wall(_end));
      _start = dayOf(_start);
      _end = dayOf(last);
      _startsAt = first.difference(_wall(_start)).inMinutes;
      _endsAt = until.difference(_wall(_end)).inMinutes;
    } else {
      _start = _shift(_start, 0, _startsAt);
      _end = _shift(_end, 0, _endsAt);
    }
  });

  void _pickDay(DateTime d) {
    final t = _pickingEnd ? _end : _start;
    final moved = DateTime(d.year, d.month, d.day, t.hour, t.minute);
    _pickingEnd ? _setEnd(moved) : _setStart(moved);
  }

  void _save() {
    if (!_ready) return;
    final rrule = _freq == null ? null : 'FREQ=$_freq';
    final end = _allDay ? _shift(_end, 1, 0) : _end;
    final sig =
        'manual|${_title.text}|${_start.toIso8601String()}|${end.toIso8601String()}|$rrule';
    Navigator.pop(
      context,
      CalendarEvent(
        id: 'man_${fnv1aHex(sig)}',
        title: _title.text,
        startTime: _start,
        endTime: end,
        location: _location.text,
        description: _description.text,
        source: EventSource.manual,
        sourceId: 'manual',
        rrule: rrule,
      ),
    );
  }

  String _date(DateTime t) => DateFormat(
    t.year == widget.now.year ? 'EEE, MMM d' : 'EEE, MMM d, yyyy',
  ).format(t);

  Widget _row(String label, Widget child) => Row(
    children: [
      SizedBox(
        width: 58,
        child: Text(label, style: Theme.of(context).textTheme.labelMedium),
      ),
      Expanded(child: child),
    ],
  );

  Widget _moment(
    String label,
    DateTime t, {
    required bool end,
    required ValueChanged<DateTime> onChanged,
  }) => _row(
    label,
    Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: JuneTextButton(
              label: _date(t),
              active: _pickingEnd == end,
              onTap: () => setState(() => _pickingEnd = end),
            ),
          ),
        ),
        if (!_allDay)
          JuneTimeField(
            value: TimeOfDay.fromDateTime(t),
            onChanged: (v) =>
                onChanged(DateTime(t.year, t.month, t.day, v.hour, v.minute)),
          ),
      ],
    ),
  );

  Widget _when() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _moment('Starts', _start, end: false, onChanged: _setStart),
      const SizedBox(height: 10),
      _moment('Ends', _end, end: true, onChanged: _setEnd),
      SizedBox(
        height: 30,
        child: _backwards
            ? Padding(
                padding: const EdgeInsets.only(left: 58, top: 6),
                child: Text(
                  'Ends before it starts',
                  style: TextStyle(
                    fontFamily: JuneFonts.italic,
                    fontStyle: FontStyle.italic,
                    fontSize: 14,
                    color: juneOf(context).muted,
                  ),
                ),
              )
            : null,
      ),
      _row(
        '',
        Align(
          alignment: Alignment.centerLeft,
          child: JuneTextButton(
            label: 'All day',
            active: _allDay,
            onTap: _toggleAllDay,
          ),
        ),
      ),
      const SizedBox(height: 14),
      _row('Place', JuneField(controller: _location)),
      const SizedBox(height: 14),
      _row('Notes', JuneField(controller: _description, maxLines: 3)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final month = SizedBox(
      width: 224,
      child: JuneDatePicker(
        value: _pickingEnd ? _end : _start,
        onChanged: _pickDay,
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 520;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.editing == null ? 'New event' : 'Edit event',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    JuneField(
                      controller: _title,
                      placeholder: 'Event name',
                      autofocus: true,
                      onSubmitted: (_) => _save(),
                    ),
                    const SizedBox(height: 22),
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _when()),
                          const SizedBox(width: 36),
                          month,
                        ],
                      )
                    else ...[
                      _when(),
                      const SizedBox(height: 22),
                      Center(child: month),
                    ],
                    const SizedBox(height: 18),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: JuneSegmented<String?>(
                        options: const [
                          (null, 'Once'),
                          ('DAILY', 'Daily'),
                          ('WEEKLY', 'Weekly'),
                          ('MONTHLY', 'Monthly'),
                          ('YEARLY', 'Yearly'),
                        ],
                        value: _freq,
                        onChanged: (v) => setState(() => _freq = v),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            JuneActions(label: 'Save', onTap: _ready ? _save : null),
          ],
        );
      },
    );
  }
}

// 'one', 'following' or 'all'; null when nothing should go.
Future<String?> askRecurringDelete(BuildContext context) =>
    showJuneOverlay<String>(
      context,
      maxWidth: 500,
      builder: (context) {
        final alert = juneOf(context).alert;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Delete this repeating event?',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final (label, value) in const [
                  ('This event', 'one'),
                  ('This and following', 'following'),
                  ('All events', 'all'),
                ])
                  JuneBoilButton(
                    label: label,
                    colour: alert,
                    onTap: () => Navigator.pop(context, value),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: JuneTextButton(
                    label: 'Cancel',
                    onTap: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
