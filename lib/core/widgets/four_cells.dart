import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Four cells of equal width in one row, or two rows of two where a cell would
/// get narrower than [minWidth] at the normal text size.
class FourCells extends StatelessWidget {
  const FourCells({
    super.key,
    required this.minWidth,
    required this.gap,
    required this.rowGap,
    required this.children,
  });

  final double minWidth;
  final double gap;
  final double rowGap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final needed = 4 * context.scaled(minWidth) + 3 * gap;
      final columns = box.maxWidth < needed ? 2 : 4;
      return Wrap(
        spacing: gap,
        runSpacing: rowGap,
        children: [
          for (final child in children)
            SizedBox(
              // Rounded down so that the last column never wraps.
              width: ((box.maxWidth - (columns - 1) * gap) / columns)
                  .floorToDouble(),
              child: child,
            ),
        ],
      );
    },
  );
}
