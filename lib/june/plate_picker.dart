/// plate_picker.dart
///
/// The year's plates on the left, the user's pictures for the chosen month
/// on the right.

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/plates.dart';
import 'controls.dart';
import 'icons.dart';
import 'overlays.dart';
import 'theme.dart';

const double _thumb = 56;
const double _gap = 14;
const double _half = _thumb * 4 + _gap * 3;
const double _ring = 6;
const double junePickerWidth = _half * 2 + 36 + _ring * 2;

class JunePlatePicker extends StatefulWidget {
  final PlateStore store;
  final Map<String, dynamic> assignments;
  // The month chosen at first, 1 to 12.
  final int month;
  final ValueChanged<Map<String, dynamic>> onChanged;
  final Future<File?> Function()? pickFile;

  const JunePlatePicker({
    super.key,
    required this.store,
    required this.assignments,
    required this.month,
    required this.onChanged,
    this.pickFile,
  });

  @override
  State<JunePlatePicker> createState() => _JunePlatePickerState();
}

class _JunePlatePickerState extends State<JunePlatePicker> {
  late Map<String, dynamic> _assigned = Map.of(widget.assignments);
  late int _month = widget.month;
  List<String>? _names;
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final names = await widget.store.list();
    if (mounted) setState(() => _names = names);
  }

  void _change(Map<String, dynamic> next) {
    if (mounted) setState(() => _assigned = next);
    widget.onChanged(next);
  }

  Future<File?> _pick() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      dialogTitle: 'Choose a picture',
    );
    final path = result?.files.single.path;
    return path == null ? null : File(path);
  }

  Future<void> _add() async {
    final month = _month;
    setState(() => _adding = true);
    try {
      final file = await (widget.pickFile ?? _pick)();
      if (file == null) return;
      final name = await widget.store.add(file);
      await _load();
      _change({..._assigned, '$month': name});
    } catch (_) {
      if (mounted) {
        showJuneToast(context, 'That file is not a picture we can read');
      }
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _remove(String name) async {
    final yes = await confirmJune(
      context,
      title: 'Remove this picture from your plates?',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!yes) return;
    final file = widget.store.fileFor(name);
    await widget.store.remove(name);
    // A later picture may reuse the name, and images are cached by path.
    await FileImage(file).evict();
    await _thumbImage(file).evict();
    await _load();
    _change({..._assigned}..removeWhere((_, v) => v == name));
  }

  ResizeImage _thumbImage(File f) =>
      ResizeImage(FileImage(f), width: _thumb.toInt() * 2);

  Widget _picture(
    String name, {
    required String label,
    required bool chosen,
    required VoidCallback onTap,
    required Widget under,
  }) {
    final c = juneOf(context);
    return SizedBox(
      width: _thumb,
      child: Column(
        children: [
          JunePress(
            onTap: onTap,
            semanticLabel: label,
            selected: chosen,
            child: CustomPaint(
              foregroundPainter: chosen ? JuneRing(c.accent) : null,
              child: Container(
                width: _thumb,
                height: _thumb * 2,
                foregroundDecoration: BoxDecoration(
                  border: Border.all(color: c.rule),
                ),
                child: Image(
                  image: _thumbImage(widget.store.fileFor(name)),
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(height: 20, child: Center(child: under)),
        ],
      ),
    );
  }

  Widget _pictures(List<Widget> children) =>
      Wrap(spacing: _gap, runSpacing: 10, children: children);

  Widget _year(List<String> names) => _pictures([
    for (var m = 1; m <= 12; m++)
      _picture(
        resolvePlate(m, _assigned, names)!,
        label: DateFormat.MMM().format(DateTime(2026, m)),
        chosen: m == _month,
        onTap: () => setState(() => _month = m),
        under: ExcludeSemantics(
          child: Text(
            DateFormat.MMM().format(DateTime(2026, m)),
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ),
      ),
  ]);

  Widget _choices(List<String> names) {
    final current = resolvePlate(_month, _assigned, names);
    return _pictures([
      for (final n in names)
        _picture(
          n,
          label: n,
          chosen: n == current,
          onTap: () => _change({..._assigned, '$_month': n}),
          under: JuneTouch(
            onTap: () => _remove(n),
            semanticLabel: 'Remove $n',
            builder: (context, s) => Padding(
              padding: const EdgeInsets.all(4),
              child: JuneIcon(
                JuneGlyph.close,
                size: 12,
                color: s.hover ? juneOf(context).alert : juneOf(context).muted,
              ),
            ),
          ),
        ),
    ]);
  }

  Widget _addButton() => JuneBoilButton(
    label: _adding ? 'Adding' : 'Add your own',
    glyph: JuneGlyph.plus,
    onTap: _adding ? null : _add,
  );

  Widget _column(Widget head, Widget below) => SizedBox(
    width: _half,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 36,
          child: Align(alignment: Alignment.centerLeft, child: head),
        ),
        const SizedBox(height: 14),
        below,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final names = _names;
    if (names == null) return const SizedBox(height: 40);
    final text = Theme.of(context).textTheme;
    final title = Text('Plates', style: text.titleLarge);
    if (names.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title,
          const SizedBox(height: 14),
          _addButton(),
          const SizedBox(height: 10),
          Text(
            'Add a picture to give each month a plate',
            style: text.bodySmall,
          ),
        ],
      );
    }
    return Padding(
      // Room for the ring round the first picture.
      padding: const EdgeInsets.symmetric(horizontal: _ring),
      child: Wrap(
        spacing: 36,
        runSpacing: 28,
        children: [
          _column(title, _year(names)),
          _column(
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Plate for ${DateFormat.MMMM().format(DateTime(2026, _month))}',
                    style: text.titleSmall,
                  ),
                ),
                _addButton(),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _choices(names),
                const SizedBox(height: 6),
                Text('Best at 800 by 1600 pixels', style: text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
