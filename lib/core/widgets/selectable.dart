import 'package:material_ui/material_ui.dart';

/// Reads out [selected] and [label] together with the button inside. Without
/// the merge, a screen reader meets them as a separate, empty element.
class Selectable extends StatelessWidget {
  const Selectable({super.key, this.selected, this.label, required this.child});

  final bool? selected;
  final String? label;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(selected: selected, label: label, child: child),
  );
}
