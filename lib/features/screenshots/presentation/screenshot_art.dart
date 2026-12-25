import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../project/domain/backdrop.dart';
import '../../project/domain/screenshots.dart';
import '../domain/device_layout.dart';
import '../domain/screenshot_rules.dart';

(Color background, Color caption) screenshotColours(
  AppTokens t,
  Backdrop backdrop,
) => switch (backdrop) {
  Backdrop.violet => (t.violet, t.surface),
  Backdrop.lavender => (t.lavenderStrong, t.ink),
  Backdrop.white => (t.surface, t.ink),
  Backdrop.night => (t.ink, t.surface),
  Backdrop.lilac => (t.lilacDeep, t.surface),
};

/// Draws one screenshot, on screen and in the exported file.
class ScreenshotArt {
  const ScreenshotArt(
    this.tokens,
    this.size,
    this.shot,
    this.capture, {
    this.empty = false,
  });

  final AppTokens tokens;
  final ScreenshotSize size;
  final Screenshot shot;

  /// Null while it loads.
  final ui.Image? capture;

  /// Shows a plus sign, because there is no capture to load.
  final bool empty;

  /// Everything that changes the picture, to compare two of them.
  (ScreenshotSize, Screenshot, ui.Image?, bool) get scene =>
      (size, shot, capture, empty);

  /// Paints the picture [width] wide. The layout always happens in the pixels
  /// of the file, so the lines of a caption break at the same words everywhere.
  void paint(Canvas canvas, double width) {
    final page = Size(
      size.pixels.width.toDouble(),
      size.pixels.height.toDouble(),
    );
    final scale = width / page.width;
    final (background, colour) = screenshotColours(tokens, shot.background);
    canvas
      ..save()
      ..scale(scale)
      ..clipRect(Offset.zero & page)
      ..drawRect(Offset.zero & page, Paint()..color = background);
    _paintDevice(canvas, page, _paintCaption(canvas, page, colour), scale);
    canvas.restore();
  }

  /// Returns where the device can start.
  double _paintCaption(Canvas canvas, Size page, Color colour) {
    final margin = page.width * pageMargin;
    if (shot.caption.trim().isEmpty) return margin;
    final fontSize = page.height / 16;
    final text = TextPainter(
      text: TextSpan(
        text: shot.caption,
        style: tokens
            .heading(fontSize, color: colour)
            .copyWith(letterSpacing: 0),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: page.width - 2 * margin);
    text.paint(canvas, Offset(margin, margin));
    // Room for three lines, so that the devices of a set line up.
    final height = math.max(text.height, fontSize * 1.1 * 3);
    text.dispose();
    return margin + height + page.height * 0.07;
  }

  void _paintDevice(Canvas canvas, Size page, double top, double scale) {
    final capture = this.capture;
    final box = placeDevice(
      size.pixels,
      capture == null
          ? size.pixels
          : (width: capture.width, height: capture.height),
      top: top,
    );
    final body = Rect.fromLTWH(box.left, box.top, box.width, box.height);
    final screen = body.deflate(deviceBezel * box.unit);
    // Tablets have flatter corners, which would hide a part of the capture.
    final round = box.unit * (size == ScreenshotSize.ipad ? 0.3 : 1);
    final glass = RRect.fromRectAndRadius(screen, Radius.circular(16 * round));
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(body, Radius.circular(20 * round)),
        Paint()..color = tokens.ink,
      )
      ..drawRRect(glass, Paint()..color = tokens.surface);

    if (empty) {
      final centre = Offset(
        page.width / 2,
        (screen.top + math.min(screen.bottom, page.height)) / 2,
      );
      final arm = 14 * box.unit;
      canvas.drawPath(
        Path()
          ..addPolygon([
            centre - Offset(arm, 0),
            centre + Offset(arm, 0),
          ], false)
          ..addPolygon([
            centre - Offset(0, arm),
            centre + Offset(0, arm),
          ], false),
        Paint()
          ..color = tokens.lilac
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 * box.unit
          ..strokeCap = StrokeCap.round,
      );
    }
    if (capture == null) return;
    canvas
      ..save()
      ..clipRRect(glass);
    paintImage(
      canvas: canvas,
      rect: screen,
      image: capture,
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      // High keeps text crisp, but flickers when a picture shrinks a lot.
      filterQuality: screen.width * scale * 2 < capture.width
          ? FilterQuality.medium
          : FilterQuality.high,
    );
    canvas.restore();
  }
}
