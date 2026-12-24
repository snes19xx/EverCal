/// date_picker.dart
///
/// A small month for picking a day, drawn with the month view's own cells.

import 'package:flutter/material.dart';

import '../utils.dart';
import 'calendar_math.dart';
import 'controls.dart';
import 'icons.dart';
import 'month_view.dart';

class JuneDatePicker extends StatefulWidget {
  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  const JuneDatePicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  State<JuneDatePicker> createState() => _JuneDatePickerState();
}

class _JuneDatePickerState extends State<JuneDatePicker> {
  late DateTime _month = DateTime(widget.value.year, widget.value.month);

  @override
  void didUpdateWidget(JuneDatePicker old) {
    super.didUpdateWidget(old);
    if (!sameDay(old.value, widget.value)) {
      _month = DateTime(widget.value.year, widget.value.month);
    }
  }

  void _step(int by) =>
      setState(() => _month = DateTime(_month.year, _month.month + by));

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            JuneTextButton(
              label: 'Previous month',
              glyph: JuneGlyph.chevronLeft,
              onTap: () => _step(-1),
            ),
            Expanded(
              child: Text(
                '${fmtMonth.format(_month)} ${_month.year}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            JuneTextButton(
              label: 'Next month',
              glyph: JuneGlyph.chevronRight,
              onTap: () => _step(1),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Room for six weeks, so the dialog keeps its height.
        SizedBox(
          height: 206,
          child: JuneMonthView(
            month: _month,
            selected: widget.value,
            today: DateTime.now(),
            events: const {},
            onSelect: widget.onChanged,
            rowHeight: 30,
            compact: true,
          ),
        ),
      ],
    );
  }
}
