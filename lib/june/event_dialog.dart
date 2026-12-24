/// event_dialog.dart
///
/// The new event form, and the question asked before deleting a repeating one.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models.dart';
import '../services/ics.dart';
import 'controls.dart';
import 'date_picker.dart';
import 'inputs.dart';
import 'overlays.dart';
import 'theme.dart';
import 'tokens.dart';

Future<CalendarEvent?> showEventDialog(
  BuildContext context, {
  required DateTime initialDate,
  DateTime? now,
}) => showJuneOverlay<CalendarEvent>(
  context,
  maxWidth: 640,
  builder: (_) => _EventForm(day: initialDate, now: now ?? DateTime.now()),
);

class _EventForm extends StatefulWidget {
  final DateTime day;
  final DateTime now;
  const _EventForm({required this.day, required this.now});

  @override
  State<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<_EventForm> {
  final _title = TextEditingController();
  final _location = TextEditingController();
  final _description = TextEditingController();
  String? _freq;
  // Which of the two dates the month is setting.
  bool _pickingEnd = false;

  late DateTime _start = DateTime(
    widget.day.year,
    widget.day.month,
    widget.day.day,
    widget.now.hour,
  );
  late DateTime _end = _shift(_start, 0, 60);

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

  void _pickDay(DateTime d) {
    final t = _pickingEnd ? _end : _start;
    final moved = DateTime(d.year, d.month, d.day, t.hour, t.minute);
    _pickingEnd ? _setEnd(moved) : _setStart(moved);
  }

  void _save() {
    if (!_ready) return;
    final rrule = _freq == null ? null : 'FREQ=$_freq';
    final sig =
        'manual|${_title.text}|${_start.toIso8601String()}|${_end.toIso8601String()}|$rrule';
    Navigator.pop(
      context,
      CalendarEvent(
        id: 'man_${fnv1aHex(sig)}',
        title: _title.text,
        startTime: _start,
        endTime: _end,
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
                      'New event',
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
