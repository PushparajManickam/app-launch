import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The AppLaunch mark and name. Leads to the landing page.
class Brand extends StatelessWidget {
  const Brand({super.key});

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => context.go('/'),
    style: context.tokens.plainLink(
      context.text.titleLarge!,
      context.tokens.ink,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        CustomPaint(
          size: const Size.square(32),
          painter: BrandMarkPainter(context.tokens),
        ),
        const Flexible(child: Text('AppLaunch')),
      ],
    ),
  );
}

class BrandMarkPainter extends CustomPainter {
  const BrandMarkPainter(this.tokens);

  final AppTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 32);
    canvas.drawRRect(
      RRect.fromLTRBR(0, 0, 32, 32, const Radius.circular(9)),
      Paint()..color = tokens.violet,
    );
    canvas.drawPath(
      Path()
        ..moveTo(8, 19)
        ..relativeLineTo(8, -9)
        ..relativeLineTo(8, 9)
        ..moveTo(12, 24)
        ..relativeLineTo(8, 0),
      Paint()
        ..color = tokens.surface
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(BrandMarkPainter oldDelegate) => false;
}
