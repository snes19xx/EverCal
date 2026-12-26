/// settings_panel.dart
///
/// Every setting on one page: plates on the right, the rest on the left.
/// Changes apply as they are made.

import 'package:flutter/material.dart';

import '../models.dart';
import '../services/plates.dart';
import 'controls.dart';
import 'icons.dart';
import 'overlays.dart';
import 'plate_picker.dart';
import 'theme.dart';
import 'tokens.dart';

// A null place means automatic.
typedef PlaceAndUnit = ({String? place, WeatherUnit unit});

class JuneSettingsPanel extends StatefulWidget {
  final AppThemeSetting scheme;
  final ValueChanged<AppThemeSetting> onScheme;
  final WeatherUnit unit;
  final ValueChanged<WeatherUnit> onUnit;
  final String? place;
  final Future<PlaceAndUnit> Function() onChangePlace;
  final bool khalConnected;
  final Future<bool> Function() checkKhal;
  final Future<bool> Function() connectKhal;
  final List<String> imports;
  final Future<bool> Function(String name) onDeleteImport;
  final PlateStore plates;
  final Map<String, dynamic> assignments;
  final int month;
  final ValueChanged<Map<String, dynamic>> onPlates;

  const JuneSettingsPanel({
    super.key,
    required this.scheme,
    required this.onScheme,
    required this.unit,
    required this.onUnit,
    required this.place,
    required this.onChangePlace,
    required this.khalConnected,
    required this.checkKhal,
    required this.connectKhal,
    required this.imports,
    required this.onDeleteImport,
    required this.plates,
    required this.assignments,
    required this.month,
    required this.onPlates,
  });

  @override
  State<JuneSettingsPanel> createState() => _JuneSettingsPanelState();
}

class _JuneSettingsPanelState extends State<JuneSettingsPanel> {
  late AppThemeSetting _scheme = widget.scheme;
  late WeatherUnit _unit = widget.unit;
  late String? _place = widget.place;
  late bool _khal = widget.khalConnected;
  late final List<String> _imports = [...widget.imports];
  bool _connecting = false;

  @override
  void initState() {
    super.initState();
    if (_khal) _check();
  }

  Future<void> _check() async {
    final ok = await widget.checkKhal();
    if (mounted) setState(() => _khal = ok);
  }

  Future<void> _connect() async {
    setState(() => _connecting = true);
    final ok = await widget.connectKhal();
    if (mounted) {
      setState(() {
        _khal = ok;
        _connecting = false;
      });
    }
  }

  Future<void> _changePlace() async {
    final now = await widget.onChangePlace();
    if (mounted) {
      setState(() {
        _place = now.place;
        _unit = now.unit;
      });
    }
  }

  Future<void> _deleteImport(String name) async {
    final yes = await confirmJune(
      context,
      title: 'Delete this import and its events?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!yes || !await widget.onDeleteImport(name)) return;
    if (mounted) setState(() => _imports.remove(name));
  }

  Widget _section(String title, Widget child, {bool stacked = false}) {
    final heading = Text(title, style: Theme.of(context).textTheme.titleLarge);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: juneOf(context).rule)),
      ),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [heading, const SizedBox(height: 10), child],
            )
          : Row(
              children: [
                SizedBox(width: 180, child: heading),
                Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: child),
                ),
              ],
            ),
    );
  }

  Widget _choice<T>(
    List<(T, String)> options,
    T value,
    ValueChanged<T> onChanged,
  ) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: JuneSegmented<T>(
      options: options,
      value: value,
      onChanged: onChanged,
    ),
  );

  Widget _importList() {
    final text = Theme.of(context).textTheme;
    final value = text.titleSmall!;
    if (_imports.isEmpty) return Text('No imports', style: text.bodySmall);
    return Column(
      children: [
        for (final n in _imports)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    n,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: value.copyWith(fontFamily: JuneFonts.mono),
                  ),
                ),
                const SizedBox(width: 12),
                JuneTextButton(
                  label: 'Delete $n',
                  glyph: JuneGlyph.delete,
                  onTap: () => _deleteImport(n),
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget sections({required bool stacked}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _section(
          'Colorscheme',
          _choice(
            const [
              (AppThemeSetting.dark, 'Dark'),
              (AppThemeSetting.light, 'Light'),
              (AppThemeSetting.auto, 'Auto'),
            ],
            _scheme,
            (v) {
              setState(() => _scheme = v);
              widget.onScheme(v);
            },
          ),
          stacked: stacked,
        ),
        _section(
          'Weather unit',
          _choice(
            const [
              (WeatherUnit.celsius, 'Celsius'),
              (WeatherUnit.fahrenheit, 'Fahrenheit'),
              (WeatherUnit.kelvin, 'Kelvin'),
            ],
            _unit,
            (v) {
              setState(() => _unit = v);
              widget.onUnit(v);
            },
          ),
          stacked: stacked,
        ),
        _section(
          'Location',
          Row(
            children: [
              Flexible(
                child: Text(_place ?? 'Automatic', style: text.titleSmall),
              ),
              const SizedBox(width: 18),
              JuneTextButton(label: 'Change', onTap: _changePlace),
            ],
          ),
          stacked: stacked,
        ),
        _section(
          'khal',
          Align(
            alignment: Alignment.centerLeft,
            child: _khal
                ? Text('Connected', style: text.titleSmall)
                : JuneBoilButton(
                    label: _connecting ? 'Connecting' : 'Connect',
                    glyph: JuneGlyph.link,
                    onTap: _connecting ? null : _connect,
                  ),
          ),
          stacked: stacked,
        ),
        _section('Imports', _importList(), stacked: stacked),
      ],
    );

    final plates = Container(
      padding: const EdgeInsets.only(top: 14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: juneOf(context).rule)),
      ),
      child: JunePlatePicker(
        store: widget.plates,
        assignments: widget.assignments,
        month: widget.month,
        onChanged: widget.onPlates,
      ),
    );

    final page = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Settings', style: text.headlineSmall)),
            JuneTextButton(
              label: 'Close',
              onTap: () => Navigator.maybePop(context),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: box.maxWidth >= 880
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: sections(stacked: true)),
                        const SizedBox(width: 40),
                        SizedBox(width: junePickerWidth, child: plates),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        sections(stacked: box.maxWidth < 460),
                        plates,
                      ],
                    ),
            ),
          ),
        ),
      ],
    );

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(40, 28, 40, 20),
          child: page,
        ),
      ),
    );
  }
}
