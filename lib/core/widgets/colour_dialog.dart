import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../colours.dart';
import '../theme/app_theme.dart';
import 'labelled_field.dart';
import 'labelled_slider.dart';

/// Lets the user choose any colour. Null if they cancel.
///
/// [describe] says how well the colour works, such as its contrast.
Future<Color?> pickColour(
  BuildContext context, {
  required String title,
  required Color start,
  String Function(Color colour)? describe,
}) => showDialog<Color>(
  context: context,
  builder: (_) => _ColourDialog(title: title, start: start, describe: describe),
);

class _ColourDialog extends StatefulWidget {
  const _ColourDialog({
    required this.title,
    required this.start,
    required this.describe,
  });

  final String title;
  final Color start;
  final String Function(Color colour)? describe;

  @override
  State<_ColourDialog> createState() => _ColourDialogState();
}

class _ColourDialogState extends State<_ColourDialog> {
  /// Kept as well as [_colour], because black and grey have no hue: without
  /// it, the sliders would jump.
  late HSVColor _hsv = HSVColor.fromColor(widget.start);
  late Color _colour = widget.start;
  late final _hex = TextEditingController(text: hexOf(widget.start));
  bool _valid = true;

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _slide(HSVColor hsv) => setState(() {
    _hsv = hsv;
    // Rounded to what the code says, which is what gets saved.
    _hex.text = hexOf(hsv.toColor());
    _colour = parseHex(_hex.text)!;
    _valid = true;
  });

  void _type(String text) => setState(() {
    final colour = parseHex(text);
    _valid = colour != null;
    if (colour == null) return;
    _colour = colour;
    _hsv = HSVColor.fromColor(colour);
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final note = widget.describe?.call(_colour);
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: SizedBox(
        width: 380,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Container(
              height: 72,
              decoration: BoxDecoration(
                color: _colour,
                border: Border.all(color: t.lavenderMid),
                borderRadius: BorderRadius.circular(t.controlRadius),
              ),
            ),
            if (note != null) Semantics(liveRegion: true, child: Text(note)),
            LabelledSlider(
              label: 'Hue',
              value: _hsv.hue.round(),
              min: 0,
              max: 360,
              unit: '°',
              onChanged: (value) => _slide(_hsv.withHue(value.toDouble())),
            ),
            LabelledSlider(
              label: 'Saturation',
              value: (_hsv.saturation * 100).round(),
              min: 0,
              max: 100,
              onChanged: (value) => _slide(_hsv.withSaturation(value / 100)),
            ),
            LabelledSlider(
              label: 'Brightness',
              value: (_hsv.value * 100).round(),
              min: 0,
              max: 100,
              onChanged: (value) => _slide(_hsv.withValue(value / 100)),
            ),
            LabelledField(
              label: 'Color code',
              controller: _hex,
              onChanged: _type,
              formatters: [LengthLimitingTextInputFormatter(7)],
              help: 'Six digits, like #5B3FB8.',
              error: _valid ? null : 'Use six digits from 0 to 9 and A to F.',
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      actionsOverflowButtonSpacing: 12,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        const SizedBox(width: 12),
        FilledButton(
          onPressed: _valid ? () => Navigator.pop(context, _colour) : null,
          child: const Text('Use color'),
        ),
      ],
    );
  }
}
