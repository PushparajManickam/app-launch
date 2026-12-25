import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// One square per check, filled when it is done. Always beside a text count.
class ProgressCell extends StatelessWidget {
  const ProgressCell({super.key, required this.done, required this.radius});

  final bool done;
  final double radius;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: done ? context.tokens.violet : context.tokens.surface,
        border: Border.all(
          color: done ? context.tokens.violet : context.tokens.lilac,
          width: 2,
        ),
        borderRadius: BorderRadius.circular(radius),
      ),
    ),
  );
}
