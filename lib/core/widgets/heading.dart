import 'package:material_ui/material_ui.dart';

/// Text that screen readers list as a heading.
class Heading extends StatelessWidget {
  const Heading(this.text, {super.key, required this.level, this.style});

  final String text;
  final int level;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    headingLevel: level,
    child: Text(text, style: style),
  );
}
