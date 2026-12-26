/// add_panel.dart
///
/// The two ways to add to the calendar.

import 'package:flutter/material.dart';

import 'controls.dart';
import 'icons.dart';
import 'overlays.dart';

enum AddChoice { event, importFile }

Future<AddChoice?> showAddPanel(BuildContext context) =>
    showJuneOverlay<AddChoice>(
      context,
      maxWidth: 380,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Add to calendar',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 14,
            runSpacing: 12,
            children: [
              JuneBoilButton(
                label: 'Add event',
                glyph: JuneGlyph.add,
                onTap: () => Navigator.pop(context, AddChoice.event),
              ),
              JuneBoilButton(
                label: 'Import calendar file',
                glyph: JuneGlyph.importFile,
                onTap: () => Navigator.pop(context, AddChoice.importFile),
              ),
            ],
          ),
        ],
      ),
    );
