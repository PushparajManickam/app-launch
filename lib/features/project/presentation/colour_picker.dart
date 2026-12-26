import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/colours.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/colour_dialog.dart';
import '../../../core/widgets/section.dart';
import '../../../core/widgets/selectable.dart';
import '../domain/backdrop.dart';

/// Named colours, suggestions that fit the logo, and any other colour.
class ColourPicker extends StatelessWidget {
  const ColourPicker({
    super.key,
    required this.label,
    this.presets = const {},
    this.preset,
    required this.colour,
    required this.suggestions,
    required this.suggestionsLabel,
    required this.contrast,
    required this.contrastWith,
    this.goal = readableContrast,
    this.onPreset,
    required this.onPicked,
    this.onReset,
  });

  final String label;

  /// The named colours, with their names and shades.
  final Map<Backdrop, (String, Color)> presets;

  /// The chosen one, or null if the user picked a colour of their own.
  final Backdrop? preset;

  /// What shows now.
  final Color colour;
  final List<Color> suggestions;
  final String suggestionsLabel;

  /// How well a colour stands out from what lies on it or below it.
  final double Function(Color colour) contrast;

  /// What [contrast] compares with, such as "the text".
  final String contrastWith;

  /// The least [contrast] that is good enough.
  final double goal;
  final ValueChanged<Backdrop>? onPreset;
  final ValueChanged<Color> onPicked;

  /// Goes back to the automatic colour. Null while that is in use.
  final VoidCallback? onReset;

  String _verdict(Color colour) {
    final value = contrast(colour);
    return 'Contrast with $contrastWith: ${contrastText(value)}. '
        '${value >= goal ? 'Easy to see.' : 'Hard to see. Aim for '
                  '${contrastText(goal)} or more.'}';
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final low = contrast(colour) < goal;
    final muted = context.text.bodyMedium!.copyWith(color: t.muted);
    final own = preset == null && !suggestions.contains(colour);
    return Section(
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          ExcludeSemantics(child: Text(label, style: context.text.titleMedium)),
          if (presets.isNotEmpty)
            _row([
              for (final MapEntry(key: value, value: (name, shade))
                  in presets.entries)
                _swatch(
                  context,
                  name,
                  shade,
                  picked: value == preset,
                  onPressed: () => onPreset?.call(value),
                ),
            ]),
          Text(suggestionsLabel, style: muted),
          _row([
            for (final shade in suggestions)
              _swatch(
                context,
                '$label ${hexOf(shade)}, suggested',
                shade,
                picked: preset == null && shade == colour,
                onPressed: () => onPicked(shade),
              ),
            if (own)
              _swatch(
                context,
                '$label ${hexOf(colour)}, your color',
                colour,
                picked: true,
                onPressed: () => unawaited(_choose(context)),
              ),
          ]),
          Wrap(
            spacing: 20,
            children: [
              Selectable(
                label: label,
                child: TextButton(
                  onPressed: () => unawaited(_choose(context)),
                  child: const Text('Choose any color'),
                ),
              ),
              if (onReset != null)
                Selectable(
                  label: label,
                  child: TextButton(
                    onPressed: onReset,
                    child: const Text('Use automatic color'),
                  ),
                ),
            ],
          ),
          Semantics(
            liveRegion: true,
            child: Text(
              _verdict(colour),
              style: low ? muted.copyWith(color: t.warnText) : muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(List<Widget> swatches) =>
      Wrap(spacing: 12, runSpacing: 12, children: swatches);

  Widget _swatch(
    BuildContext context,
    String name,
    Color shade, {
    required bool picked,
    required VoidCallback onPressed,
  }) {
    final t = context.tokens;
    return Selectable(
      selected: picked,
      label: name,
      child: SizedBox.square(
        dimension: 52,
        child: TextButton(
          onPressed: onPressed,
          style: ButtonStyle(
            backgroundColor: WidgetStatePropertyAll(shade),
            shape: t.controlShape(radius: 15, picked: picked),
            side: WidgetStatePropertyAll(BorderSide(color: t.lavenderMid)),
          ),
          child: const SizedBox(),
        ),
      ),
    );
  }

  Future<void> _choose(BuildContext context) async {
    final picked = await pickColour(
      context,
      title: label,
      start: colour,
      describe: _verdict,
    );
    if (picked != null) onPicked(picked);
  }
}
