import 'package:flutter/semantics.dart' show SemanticsRole;
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'sliver_reminder.dart';

/// A part of the page that the Tab key and screen readers finish before they
/// go on to the next one. Screen readers also say its [label], and can jump to
/// the parts with a [role], such as the menu.
class Section extends StatelessWidget {
  const Section({super.key, this.role, this.label, required this.child});

  final SemanticsRole? role;
  final String? label;
  final Widget child;

  @override
  Widget build(BuildContext context) => FocusTraversalGroup(
    policy: FocusTraversalGroup.maybeOf(context),
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      role: role,
      label: label,
      child: child,
    ),
  );
}

/// A [Section] around slivers.
class SliverSection extends StatelessWidget {
  const SliverSection({super.key, this.role, required this.slivers});

  final SemanticsRole? role;
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) => FocusTraversalGroup(
    policy: FocusTraversalGroup.maybeOf(context),
    child: SliverSemantics(
      container: true,
      explicitChildNodes: true,
      role: role,
      sliver: SliverReminderGroup(slivers: slivers),
    ),
  );
}

/// Two sections side by side, or below each other in a narrow space.
class TwoColumns extends StatelessWidget {
  const TwoColumns({
    super.key,
    required this.stackBelow,
    required this.gap,
    required this.stackedGap,
    this.shares = (3, 2),
    required this.first,
    required this.second,
  });

  /// The width at which there is just enough room for two columns.
  final double stackBelow;
  final double gap;
  final double stackedGap;

  /// How the columns divide the width.
  final (int, int) shares;
  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    final start = Section(child: first), end = Section(child: second);
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < context.scaled(stackBelow)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: stackedGap,
              children: [start, end],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: gap,
              children: [
                Expanded(flex: shares.$1, child: start),
                Expanded(flex: shares.$2, child: end),
              ],
            ),
    );
  }
}
