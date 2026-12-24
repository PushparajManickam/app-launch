import 'package:material_ui/material_ui.dart';

/// Text that screen readers list as a heading.
class Heading extends StatelessWidget {
  const Heading(
    this.text, {
    super.key,
    required this.level,
    this.style,
    this.focusNode,
  });

  final String text;
  final int level;
  final TextStyle? style;

  /// For a link that leads here, so that Tab goes on from the heading. The Tab
  /// key itself does not stop at it.
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final heading = Semantics(
      header: true,
      headingLevel: level,
      child: Text(text, style: style),
    );
    return focusNode == null
        ? heading
        : Focus(focusNode: focusNode, skipTraversal: true, child: heading);
  }
}

/// The main heading of a page or a step. If a key press opened that, the focus
/// moves here: a screen reader reads the heading, and Tab goes on from it.
class PageHeading extends StatefulWidget {
  const PageHeading(this.text, {super.key, this.focusNode, this.style});

  final String text;
  final FocusNode? focusNode;
  final TextStyle? style;

  @override
  State<PageHeading> createState() => _PageHeadingState();
}

class _PageHeadingState extends State<PageHeading> {
  late final _node = widget.focusNode ?? FocusNode();

  @override
  void initState() {
    super.initState();
    // On a new page, or after a click, only a scope has the focus.
    if (FocusManager.instance.primaryFocus is! FocusScopeNode?) {
      _node.requestFocus();
    }
  }

  @override
  void dispose() {
    if (widget.focusNode == null) _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Heading(widget.text, level: 1, style: widget.style, focusNode: _node);
}
