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
  final VoidCallback onToday;
  final VoidCallback onToggleMode;
  final VoidCallback onToggleDay;
  final VoidCallback onAdd;
  final VoidCallback onSettings;
  final void Function(CalendarEvent) onEdit;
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
    required this.onToday,
    required this.onToggleMode,
    required this.onToggleDay,
    required this.onAdd,
    required this.onSettings,
    required this.onEdit,
    required this.onDelete,
  });

  static const double _dayWidth = 250;

  @override
  Widget build(BuildContext context) {
    final c = juneOf(context);
    return Scaffold(
      backgroundColor: c.paper,
      body: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth < 600) return _narrow(box);
          // The plate slot is exactly 1:2, half the window height wide, so
          // an 800 by 1600 picture drops in whole with nothing to adjust.
          // Month only, and only while the month block keeps 420 px.
          final isMonth = mode == CalendarViewMode.month;
          final plateWidth = box.maxHeight / 2;
          final left =
              box.maxWidth - (dayColumnOpen ? _dayWidth : 0) - plateWidth;
          final showPlate =
              isMonth && plate != null && plate!.existsSync() && left >= 420;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _platePanel(context, showPlate, plateWidth),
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
            child: LayoutBuilder(
              builder: (context, b) => SingleChildScrollView(
                child: _monthBlock(b.maxWidth, b.maxHeight),
              ),
            ),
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

  // The block grows with the window, so full screen reads like a large wall
  // calendar and a small float stays compact.
  Widget _monthBlock(double w, double h) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: (w * 0.75).clamp(420.0, 680.0)),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        JuneTitle(month: month),
        SizedBox(height: (h * 0.05).clamp(28.0, 56.0)),
        _grid(rowHeight: (h * 0.065).clamp(44.0, 64.0)),
      ],
    ),
  );

  Widget _header() => JuneHeader(
    month: month,
    mode: mode,
    dayColumnOpen: dayColumnOpen,
    onPrev: onPrev,
    onNext: onNext,
    onToday: onToday,
    onToggleMode: onToggleMode,
    onToggleDay: onToggleDay,
    onAdd: onAdd,
    onSettings: onSettings,
  );

  Widget _grid({double rowHeight = 48}) => mode == CalendarViewMode.month
      ? JuneMonthView(
          rowHeight: rowHeight,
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
    onEdit: onEdit,
    onDelete: onDelete,
  );

  // I animate a 0 to 1 share of the slot. Animating the width itself makes
  // the plate lag behind a window resize.
  Widget _platePanel(BuildContext context, bool show, double width) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: show ? 1 : 0),
      duration: _dur(context),
      curve: juneCalm,
      builder: (context, k, _) {
        if (k <= 0.001) return const SizedBox.shrink();
        return SizedBox(
          key: const ValueKey('plate-slot'),
          width: width * k,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.centerRight,
              minWidth: width,
              maxWidth: width,
              child: Opacity(
                opacity: k,
                child: JunePlate(file: plate),
              ),
            ),
          ),
        );
      },
    );
  }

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
          Center(child: _monthBlock(box.maxWidth, 640))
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
