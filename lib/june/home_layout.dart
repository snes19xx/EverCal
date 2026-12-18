/// home_layout.dart
///
/// The whole window: plate, calendar and the collapsible day column on one
/// sheet of paper. Pure view over the state CalendarHome owns.

import 'dart:io';

import 'package:flutter/material.dart';

import '../models.dart';
import '../services/weather.dart';
import 'day_column.dart';
import 'header.dart';
import 'month_view.dart';
import 'plate.dart';
import 'theme.dart';
import 'week_view.dart';
import 'tokens.dart';

class JuneHomeLayout extends StatelessWidget {
  final CalendarViewMode mode;
  final DateTime month;
  final DateTime selected;
  final DateTime today;
  final Map<DateTime, List<CalendarEvent>> events;
  final WeatherReport? weather;
  final WeatherUnit unit;
  final File? plate;
  final bool dayColumnOpen;
  final ScrollController weekScroll;

  final ValueChanged<DateTime> onSelect;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onToggleMode;
  final VoidCallback onToggleDay;
  final VoidCallback onAdd;
  final VoidCallback onSettings;
  final void Function(CalendarEvent) onDelete;

  const JuneHomeLayout({
    super.key,
    required this.mode,
    required this.month,
    required this.selected,
    required this.today,
    required this.events,
    required this.weather,
    required this.unit,
    required this.plate,
    required this.dayColumnOpen,
    required this.weekScroll,
    required this.onSelect,
    required this.onPrev,
    required this.onNext,
    required this.onToggleMode,
    required this.onToggleDay,
    required this.onAdd,
    required this.onSettings,
    required this.onDelete,
  });

  static const double _dayWidth = 280;

  @override
  Widget build(BuildContext context) {
    final c = juneOf(context);
    return Scaffold(
      backgroundColor: c.paper,
      body: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth < 600) return _narrow(box);
          // The calendar keeps at least 560 px; the plate takes up to a third
          // of what's left and steps aside rather than going under 200 px.
          final room = (box.maxWidth - (dayColumnOpen ? _dayWidth : 0) - 560)
              .clamp(0.0, double.infinity);
          final plateWidth = mode == CalendarViewMode.month
              ? (box.maxWidth * 0.33).clamp(0.0, room)
              : (room >= 108 ? 108.0 : 0.0);
          final showPlate =
              plate != null &&
              plate!.existsSync() &&
              plateWidth >= (mode == CalendarViewMode.month ? 200 : 108);

          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showPlate)
                AnimatedContainer(
                  duration: _dur(context),
                  curve: juneCalm,
                  width: plateWidth,
                  child: JunePlate(file: plate),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(48, 40, 40, 32),
                  child: _calendar(),
                ),
              ),
              _collapsibleDay(context, box.maxHeight),
            ],
          );
        },
      ),
    );
  }

  Duration _dur(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : juneFade;

  // Month is a compact block in the upper part of the paper, title centred
  // over the grid as on a printed calendar; week fills the height.
  Widget _calendar() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (mode == CalendarViewMode.month)
        Expanded(
          child: Align(
            alignment: const Alignment(0, -0.45),
            child: SingleChildScrollView(child: _monthBlock()),
          ),
        )
      else ...[
        Align(
          alignment: Alignment.centerLeft,
          child: JuneTitle(month: month),
        ),
        const SizedBox(height: 24),
        Expanded(child: _grid()),
      ],
      const SizedBox(height: 20),
      _header(),
    ],
  );

  Widget _monthBlock() => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 520),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        JuneTitle(month: month),
        const SizedBox(height: 40),
        _grid(),
      ],
    ),
  );

  Widget _header() => JuneHeader(
    month: month,
    mode: mode,
    dayColumnOpen: dayColumnOpen,
    onPrev: onPrev,
    onNext: onNext,
    onToggleMode: onToggleMode,
    onToggleDay: onToggleDay,
    onAdd: onAdd,
    onSettings: onSettings,
  );

  Widget _grid() => mode == CalendarViewMode.month
      ? JuneMonthView(
          month: month,
          selected: selected,
          today: today,
          events: events,
          onSelect: onSelect,
        )
      : JuneWeekView(
          anyDayInWeek: month,
          selected: selected,
          today: today,
          events: events,
          onSelect: onSelect,
          scroll: weekScroll,
        );

  Widget _dayColumn() => JuneDayColumn(
    date: selected,
    today: today,
    events:
        events[DateTime(selected.year, selected.month, selected.day)] ??
        const [],
    weather: weather,
    unit: unit,
    onCollapse: onToggleDay,
    onDelete: onDelete,
  );

  // I animate the width and only build the column while it has room, so a
  // collapsed column leaves nothing behind.
  Widget _collapsibleDay(BuildContext context, double height) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: dayColumnOpen ? _dayWidth : 0),
      duration: _dur(context),
      curve: juneCalm,
      builder: (context, w, _) {
        if (w < 1) return const SizedBox.shrink();
        return SizedBox(
          width: w,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: _dayWidth,
              maxWidth: _dayWidth,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 40, 32, 32),
                child: _dayColumn(),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _narrow(BoxConstraints box) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (mode == CalendarViewMode.month)
          Center(child: _monthBlock())
        else
          SizedBox(height: 460, child: _grid()),
        const SizedBox(height: 20),
        _header(),
        if (dayColumnOpen) ...[
          const SizedBox(height: 32),
          SizedBox(height: 480, child: _dayColumn()),
        ],
      ],
    ),
  );
}
