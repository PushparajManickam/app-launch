import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/store_limits.dart';
import '../../../core/theme/app_theme.dart';
import '../../project/domain/project.dart';
import 'logo_art.dart';
import 'symbol_cubit.dart';

/// The app's icon as a launcher shows it. [corner] is a share of the width.
class AppIcon extends StatelessWidget {
  const AppIcon({
    super.key,
    required this.project,
    required this.size,
    this.corner = 0.27,
  });

  final Project project;
  final double size;
  final double corner;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _IconPainter(
      LogoArt(
        context.tokens,
        project,
        context.select((SymbolCubit c) => c.state[project.id]?.image),
      ),
      corner,
    ),
  );
}

class _IconPainter extends CustomPainter {
  const _IconPainter(this.art, this.corner);

  final LogoArt art;
  final double corner;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.width * corner),
    );
    canvas
      ..clipRRect(shape)
      ..drawRRect(shape, Paint()..color = art.background);
    art.paintSymbol(
      canvas,
      size.center(Offset.zero),
      size.width *
          AdaptiveIcon.safeZone.value /
          AdaptiveIcon.visible.value *
          art.size /
          100,
    );
    // A white icon needs an edge on a white page.
    canvas.drawRRect(
      shape.deflate(0.5),
      Paint()
        ..color = art.tokens.lavenderStrong
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_IconPainter old) => true;
}
