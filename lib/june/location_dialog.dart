/// location_dialog.dart
///
/// Where the weather is for, and the unit it is shown in.

import 'package:flutter/material.dart';

import '../models.dart';
import 'controls.dart';
import 'icons.dart';
import 'inputs.dart';
import 'overlays.dart';

// {'useAuto': true, 'unit': u} or {'city': name, 'unit': u}; null on cancel.
Future<Map<String, dynamic>?> showLocationDialog(
  BuildContext context, {
  required WeatherUnit unit,
}) => showJuneOverlay<Map<String, dynamic>>(
  context,
  maxWidth: 400,
  builder: (_) => _LocationForm(unit: unit),
);

class _LocationForm extends StatefulWidget {
  final WeatherUnit unit;
  const _LocationForm({required this.unit});

  @override
  State<_LocationForm> createState() => _LocationFormState();
}

class _LocationFormState extends State<_LocationForm> {
  final _city = TextEditingController();
  late WeatherUnit _unit = widget.unit;

  @override
  void dispose() {
    _city.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(context, {'city': _city.text, 'unit': _unit});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Weather location', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        JuneField(
          controller: _city,
          placeholder: 'City name',
          autofocus: true,
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 18),
        JuneBoilButton(
          label: 'Use automatic location',
          glyph: JuneGlyph.myLocation,
          onTap: () => Navigator.pop(context, {'useAuto': true, 'unit': _unit}),
        ),
        const SizedBox(height: 22),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: JuneSegmented<WeatherUnit>(
            options: const [
              (WeatherUnit.celsius, 'Celsius'),
              (WeatherUnit.fahrenheit, 'Fahrenheit'),
              (WeatherUnit.kelvin, 'Kelvin'),
            ],
            value: _unit,
            onChanged: (v) => setState(() => _unit = v),
          ),
        ),
        const SizedBox(height: 24),
        JuneActions(label: 'Save', onTap: _save),
      ],
    ),
  );
}
