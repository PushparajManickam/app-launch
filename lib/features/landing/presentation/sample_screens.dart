import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/kolam.dart';

/// Three captioned screenshots of the sample app, Kolam Daily.
class SampleScreens extends StatelessWidget {
  const SampleScreens({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      image: true,
      label: 'Three sample screenshots with captions',
      excludeSemantics: true,
      child: Row(
        spacing: 16,
        children: [
          for (final (caption, background, color, screen) in [
            (
              'Draw a new kolam every morning',
              t.violet,
              t.surface,
              _Screen.pattern,
            ),
            (
              'Follow the dots, stroke by stroke',
              t.lavenderStrong,
              t.ink,
              _Screen.dots,
            ),
            (
              'Keep every pattern you finish',
              t.ink,
              t.surface,
              _Screen.collection,
            ),
          ])
            Expanded(
              child: AspectRatio(
                aspectRatio: 9 / 17,
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  padding: const EdgeInsets.fromLTRB(14, 18, 14, 0),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(t.cardRadius),
                  ),
                  // Lets the phone run off the bottom edge.
                  child: SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: [
                        Text(
                          caption,
                          // Part of a picture, so it keeps the picture's size.
                          textScaler: TextScaler.noScaling,
                          style: t.heading(
                            context.fluid(0.017, 14, 23),
                            color: color,
                          ),
                        ),
                        AspectRatio(
                          aspectRatio: 160 / 260,
                          child: CustomPaint(
                            painter: _ScreenPainter(t, screen),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

enum _Screen { pattern, dots, collection }

class _ScreenPainter extends CustomPainter {
  const _ScreenPainter(this.tokens, this.screen);

  final AppTokens tokens;
  final _Screen screen;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..scale(size.width / 160);
    void box(double x, double y, double w, double h, double r, Color color) =>
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(r),
          ),
          Paint()..color = color,
        );

    box(0, 0, 160, 280, 20, tokens.surface);
    switch (screen) {
      case _Screen.pattern:
        box(20, 22, 70, 10, 5, tokens.ink);
        canvas
          ..save()
          ..translate(20, 50)
          ..scale(1.2);
        paintKolam(canvas, tokens.violet, tokens.lavenderStrong, 3);
        canvas.restore();
        box(20, 196, 120, 30, 10, tokens.violet);
      case _Screen.dots:
        box(20, 22, 50, 10, 5, tokens.ink);
        for (final x in const [40.0, 80.0, 120.0]) {
          for (final y in const [70.0, 110.0, 150.0]) {
            canvas.drawCircle(Offset(x, y), 5, Paint()..color = tokens.lilac);
          }
        }
        canvas.drawPath(
          Path()
            ..moveTo(20, 110)
            ..cubicTo(20, 40, 60, 90, 80, 50)
            ..cubicTo(100, 10, 140, 40, 140, 110),
          strokePaint(tokens.violet, 5),
        );
        box(20, 200, 120, 8, 4, tokens.lavender);
        box(20, 200, 52, 8, 4, tokens.violet);
      case _Screen.collection:
        box(20, 22, 60, 10, 5, tokens.ink);
        for (final x in const [20.0, 84.0]) {
          for (final y in const [48.0, 112.0, 176.0]) {
            box(x, y, 56, 56, 12, tokens.lavender);
          }
        }
        for (final (x, turn) in const [(28.0, 0.0), (92.0, math.pi / 4)]) {
          canvas
            ..save()
            ..translate(x + 20, 76)
            ..scale(.4)
            ..rotate(turn)
            ..translate(-50, -50)
            ..drawPath(kolamPath(), strokePaint(tokens.violet, 5))
            ..restore();
        }
        final thin = strokePaint(tokens.violet, 2.4);
        canvas
          ..drawCircle(const Offset(48, 140), 15, thin)
          ..drawPath(
            Path()..addPolygon(const [
              Offset(112, 124),
              Offset(128, 140),
              Offset(112, 156),
              Offset(96, 140),
            ], true),
            thin,
          );
    }
  }

  @override
  bool shouldRepaint(_ScreenPainter old) => false;
}
