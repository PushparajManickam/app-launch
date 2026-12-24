import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Four crossing loops on a 100 x 100 grid: the sample app's symbol.
Path kolamPath() => Path()
  ..moveTo(50, 50)
  ..cubicTo(26, 6, 74, 6, 50, 50)
  ..cubicTo(94, 26, 94, 74, 50, 50)
  ..cubicTo(74, 94, 26, 94, 50, 50)
  ..cubicTo(6, 74, 6, 26, 50, 50)
  ..close();

Paint strokePaint(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

/// The loops once upright in [front] and once turned 45 degrees in [back].
void paintKolam(Canvas canvas, Color front, Color back, double width) {
  final path = kolamPath();
  canvas
    ..save()
    ..translate(50, 50)
    ..rotate(math.pi / 4)
    ..translate(-50, -50)
    ..drawPath(path, strokePaint(back, width))
    ..restore()
    ..drawPath(path, strokePaint(front, width));
}

void paintDashed(Canvas canvas, Path path, Paint paint, double on, double off) {
  for (final metric in path.computeMetrics()) {
    for (var at = 0.0; at < metric.length; at += on + off) {
      canvas.drawPath(metric.extractPath(at, at + on), paint);
    }
  }
}

/// The sample icon under one launcher crop.
class KolamIcon extends CustomPainter {
  const KolamIcon(this.tokens, this.radius);

  final AppTokens tokens;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    canvas.drawRRect(
      RRect.fromLTRBR(0, 0, 100, 100, Radius.circular(radius)),
      Paint()..color = tokens.violet,
    );
    paintKolam(canvas, tokens.surface, tokens.lavenderMid, 3.4);
  }

  @override
  bool shouldRepaint(KolamIcon old) => old.radius != radius;
}
