import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Slides in at the top once everything above it is scrolled away, and stays
/// there. Takes no room in the page itself.
///
/// Flutter's own pinned headers always take room, also next to what they repeat.
class SliverReminder extends SingleChildRenderObjectWidget {
  const SliverReminder({super.key, required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSliverReminder();
}

/// Slivers with a [SliverReminder] among them.
///
/// Flutter takes a whole group for pinned if one of its slivers is, and then
/// never scrolls back up to what gets the focus.
class SliverReminderGroup extends SliverMainAxisGroup {
  const SliverReminderGroup({super.key, required super.slivers});

  @override
  RenderSliverMainAxisGroup createRenderObject(BuildContext context) =>
      _RenderSliverReminderGroup();
}

class _RenderSliverReminderGroup extends RenderSliverMainAxisGroup {
  @override
  void performLayout() {
    super.performLayout();
    geometry = geometry!.copyWith(maxScrollObstructionExtent: 0);
  }
}

class _RenderSliverReminder extends RenderSliverSingleBoxAdapter {
  /// How much of the child has slid in.
  double get _shown =>
      math.min(child!.size.height, 2 * constraints.scrollOffset);

  @override
  void performLayout() {
    child!.layout(constraints.asBoxConstraints(), parentUsesSize: true);
    final height = child!.size.height;
    final painted = math.min(_shown, constraints.remainingPaintExtent);
    (child!.parentData! as SliverPhysicalParentData).paintOffset = Offset(
      0,
      _shown - height,
    );
    geometry = SliverGeometry(
      paintOrigin: constraints.overlap,
      paintExtent: painted,
      layoutExtent: 0,
      maxPaintExtent: height,
      // Keeps whatever gets the focus from ending up behind the child.
      maxScrollObstructionExtent: height,
      hasVisualOverflow: true,
    );
  }

  @override
  double childMainAxisPosition(RenderBox child) => _shown - child.size.height;
}
