import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A slider for whole numbers, with its label and value above.
class LabelledSlider extends StatelessWidget {
  const LabelledSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    this.step = 1,
    this.unit = '%',
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final int step;
  final String unit;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final style = context.text.titleMedium!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              Expanded(child: Text(label, style: style)),
              Text(
                '$value$unit',
                style: style.copyWith(
                  fontWeight: FontWeight.w500,
                  color: context.tokens.muted,
                ),
              ),
            ],
          ),
        ),
        MergeSemantics(
          child: Semantics(
            label: label,
            child: Slider(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
              min: min.toDouble(),
              max: max.toDouble(),
              divisions: (max - min) ~/ step,
              value: value.clamp(min, max).toDouble(),
              semanticFormatterCallback: (value) => '${value.round()}$unit',
              onChanged: (value) => onChanged(value.round()),
            ),
          ),
        ),
      ],
    );
  }
}
