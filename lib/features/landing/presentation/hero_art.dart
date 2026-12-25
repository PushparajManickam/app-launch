import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kolam.dart';

/// The sample icon drawn over the Android adaptive icon keylines.
class HeroArt extends StatelessWidget {
  const HeroArt({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label:
        'An app icon drawn over the Android adaptive icon keylines: a 108 dp '
        'canvas, a 72 dp visible area and a 66 dp safe zone',
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 580),
      child: AspectRatio(
        aspectRatio: 1,
        child: CustomPaint(painter: _HeroPainter(context.tokens)),
      ),
    ),
  );
}

class _HeroPainter extends CustomPainter {
  const _HeroPainter(this.tokens);

  final AppTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 560);
    const frame = Rect.fromLTRB(10, 10, 550, 550);
    canvas.drawRect(frame, Paint()..color = tokens.lavenderPale);
    final guides = Path()
      ..addPolygon([frame.topLeft, frame.bottomRight], false)
      ..addPolygon([frame.topRight, frame.bottomLeft], false);
    for (final at in const [100.0, 280.0, 460.0]) {
      guides
        ..addPolygon([Offset(at, 10), Offset(at, 550)], false)
        ..addPolygon([Offset(10, at), Offset(550, at)], false);
    }
    canvas.drawPath(guides, strokePaint(tokens.lavenderStrong, 1.5));
    paintDashed(
      canvas,
      Path()..addRect(frame),
      strokePaint(tokens.lilac, 2)..strokeCap = StrokeCap.butt,
      8,
      7,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(100, 100, 460, 460, const Radius.circular(98)),
      Paint()..color = tokens.violet,
    );

    canvas
      ..save()
      ..translate(115, 115)
      ..scale(3.3);
    paintKolam(canvas, tokens.surface, tokens.lavenderMid, 3.4);
    final dot = Paint()..color = tokens.surface;
    for (final at in const [
      Offset(50, 27),
      Offset(73, 50),
      Offset(50, 73),
      Offset(27, 50),
    ]) {
      canvas.drawCircle(at, 3, dot);
    }
    canvas.restore();

    paintDashed(
      canvas,
      Path()..addOval(Rect.fromCircle(center: frame.center, radius: 165)),
      strokePaint(tokens.surface, 2)..strokeCap = StrokeCap.butt,
      4,
      6,
    );

    _label(canvas, 'Canvas 108 dp', const Rect.fromLTWH(20, 20, 156, 32));
    _label(
      canvas,
      'What people see 72 dp',
      const Rect.fromLTWH(166, 62, 228, 30),
    );
    _label(canvas, 'Safe zone 66 dp', const Rect.fromLTWH(188, 472, 184, 30));
  }

  void _label(Canvas canvas, String text, Rect box) {
    canvas.drawRect(box, Paint()..color = tokens.lavenderPale);
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Albert Sans',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: tokens.violetDark,
        ),
      ),
    )..layout();
    painter.paint(
      canvas,
      box.center - Offset(painter.width / 2, painter.height / 2),
    );
    painter.dispose();
  }

  @override
  bool shouldRepaint(_HeroPainter old) => false;
}
