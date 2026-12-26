import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../core/colours.dart';
import '../../../core/theme/app_theme.dart';
import '../../project/domain/backdrop.dart';
import '../../project/domain/screenshots.dart';
import '../../project/domain/shot_layout.dart';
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

/// The same with the colours that the user chose freely.
(Color background, Color text) coloursOfShot(AppTokens t, Screenshot shot) {
  final (background, text) = switch (shot.ownBackground) {
    null => screenshotColours(t, shot.background),
    final own => (own, readableOn(own)),
  };
  return (background, shot.ownText ?? text);
}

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
  /// of the file, so the lines of a text break at the same words everywhere.
  void paint(Canvas canvas, double width) {
    final page = Size(
      size.pixels.width.toDouble(),
      size.pixels.height.toDouble(),
    );
    final scale = width / page.width;
    final (background, colour) = coloursOfShot(tokens, shot);
    canvas
      ..save()
      ..scale(scale)
      ..clipRect(Offset.zero & page)
      ..drawRect(Offset.zero & page, Paint()..color = background);
    final texts = _Texts(tokens, shot, page, colour);
    _paintDevice(canvas, page, texts.end, scale);
    // Last, so that a text that was moved onto the device still shows.
    texts.paint(canvas);
    canvas.restore();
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
    final layout = shot.layout;
    final zoom = layout.deviceSize / 100;
    final unit = box.unit * zoom;
    // Below the device, the text pushes it up instead of down.
    final boxTop = layout.place == TextPlace.above
        ? box.top
        : page.height - box.top - box.height;
    final body = Rect.fromCenter(
      center: Offset(
        box.left + box.width / 2 + page.width * layout.device.x / 100,
        boxTop + box.height / 2 + page.height * layout.device.y / 100,
      ),
      width: box.width * zoom,
      height: box.height * zoom,
    );
    final screen = body.deflate(deviceBezel * unit);
    // Tablets have flatter corners, which would hide a part of the capture.
    final round = unit * (size == ScreenshotSize.ipad ? 0.3 : 1);
    final glass = RRect.fromRectAndRadius(screen, Radius.circular(16 * round));
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(body, Radius.circular(20 * round)),
        Paint()..color = tokens.ink,
      )
      ..drawRRect(glass, Paint()..color = tokens.surface);

    if (empty) {
      final centre = Offset(
        screen.center.dx,
        (math.max(screen.top, 0) + math.min(screen.bottom, page.height)) / 2,
      );
      final arm = 14 * unit;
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
          ..strokeWidth = 5 * unit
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

/// The title and the caption of a screenshot, in the pixels of the file.
class _Texts {
  factory _Texts(AppTokens tokens, Screenshot shot, Size page, Color colour) {
    final margin = page.width * pageMargin;
    final large = page.height / 16;
    TextPainter? text(String words, double fontSize) => words.trim().isEmpty
        ? null
        : (TextPainter(
            text: TextSpan(
              text: words,
              style: tokens
                  .heading(fontSize, color: colour)
                  .copyWith(letterSpacing: 0),
            ),
            textAlign: switch (shot.layout.side) {
              TextSide.left => TextAlign.left,
              TextSide.center => TextAlign.center,
              TextSide.right => TextAlign.right,
            },
            textWidthBasis: TextWidthBasis.longestLine,
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: page.width - 2 * margin));

    final title = text(shot.title, large);
    final caption = text(shot.caption, title == null ? large : large * 0.55);
    if (title == null && caption == null) {
      return _Texts._(shot.layout, page, null, null, 0, 0, margin);
    }
    final captionStart = title == null ? 0.0 : title.height + large * 0.3;
    // Room for three lines, so that the devices of a set line up.
    final height = math.max(
      captionStart + (caption?.height ?? 0),
      large * 1.1 * 3,
    );
    return _Texts._(
      shot.layout,
      page,
      title,
      caption,
      shot.layout.place == TextPlace.above
          ? margin
          : page.height - margin - height,
      captionStart,
      margin + height + page.height * 0.07,
    );
  }

  const _Texts._(
    this._layout,
    this._page,
    this._title,
    this._caption,
    this._top,
    this._captionStart,
    this.end,
  );

  final ShotLayout _layout;
  final Size _page;
  final TextPainter? _title;
  final TextPainter? _caption;
  final double _top;

  /// From [_top] to the caption.
  final double _captionStart;

  /// How far the texts keep the device from their edge of the picture.
  final double end;

  void paint(Canvas canvas) {
    _paint(canvas, _title, _top, _layout.title);
    _paint(canvas, _caption, _top + _captionStart, _layout.caption);
  }

  void _paint(Canvas canvas, TextPainter? text, double top, Shift shift) {
    if (text == null) return;
    final margin = _page.width * pageMargin;
    final right = _page.width - margin - text.width;
    final left = switch (_layout.side) {
      TextSide.left => margin,
      TextSide.center => (_page.width - text.width) / 2,
      TextSide.right => right,
    };
    // A text never leaves the margins, so the store shows all of it.
    double keep(double at, double end) =>
        at.clamp(margin, math.max(margin, end));
    text
      ..paint(
        canvas,
        Offset(
          keep(left + _page.width * shift.x / 100, right),
          keep(
            top + _page.height * shift.y / 100,
            _page.height - margin - text.height,
          ),
        ),
      )
      ..dispose();
  }
}
