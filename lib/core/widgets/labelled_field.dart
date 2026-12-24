import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A text field with its label above and help or an error below.
class LabelledField extends StatelessWidget {
  const LabelledField({
    super.key,
    required this.label,
    required this.controller,
    required this.onChanged,
    required this.help,
    this.error,
    this.formatters,
    this.keyboardType,
    this.wraps = false,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String help;
  final String? error;
  final List<TextInputFormatter>? formatters;
  final TextInputType? keyboardType;

  /// Grows with long text, which still has no line breaks.
  final bool wraps;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      ExcludeSemantics(
        child: Text(
          label,
          style: context.text.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      Semantics(
        label: label,
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          maxLines: wraps ? null : 1,
          inputFormatters: [
            if (wraps) FilteringTextInputFormatter.singleLineFormatter,
            ...?formatters,
          ],
          keyboardType: keyboardType,
          autocorrect: false,
          enableSuggestions: false,
          style: context.text.bodyLarge!.copyWith(fontSize: 19, height: 1.2),
          decoration: InputDecoration(helperText: help, errorText: error),
        ),
      ),
    ],
  );
}
