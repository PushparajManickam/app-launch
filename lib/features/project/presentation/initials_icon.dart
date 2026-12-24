import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/project.dart';

/// Stands in for the app's icon until the user makes one.
class InitialsIcon extends StatelessWidget {
  const InitialsIcon({super.key, required this.name, required this.size});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.tokens.violet,
        borderRadius: BorderRadius.circular(size * 0.27),
      ),
      child: Text(
        initialsOf(name),
        textScaler: TextScaler.noScaling,
        style: context.tokens.heading(
          size * 0.42,
          weight: FontWeight.w700,
          color: context.tokens.surface,
        ),
      ),
    ),
  );
}
