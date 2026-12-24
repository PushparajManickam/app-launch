import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

enum ShotLayout {
  captionTop('Caption above'),
  captionBottom('Caption below'),
  full('Screenshot only');

  const ShotLayout(this.label);
  final String label;
}

class ShotStyle {
  const ShotStyle({
    this.background = 0xFF0F4F47,
    this.layout = ShotLayout.captionTop,
    this.frame = true,
  });
  final int background;
  final ShotLayout layout;
  final bool frame;

  ShotStyle copyWith({int? background, ShotLayout? layout, bool? frame}) =>
      ShotStyle(
        background: background ?? this.background,
        layout: layout ?? this.layout,
        frame: frame ?? this.frame,
      );
}

/// Draws one store image. Every measure scales from [size], so the preview and
/// the exported file match.
void paintShot(
  Canvas canvas,
  Size size,
  ShotStyle style,
  String caption,
  ui.Image? shot,
  String? fontFamily,
) {
  final rect = Offset.zero & size;
  final background = Color(style.background);
  canvas
    ..clipRect(rect)
    ..drawRect(rect, Paint()..color = background);
  final ink = background.computeLuminance() > 0.4
      ? const Color(0xFF12302B)
      : Colors.white;

  final landscape = size.width > size.height;
  if (landscape) {
    final hasShot = shot != null;
    final area = Rect.fromLTWH(
      size.width * 0.07,
      0,
      size.width * (hasShot ? 0.5 : 0.86),
      size.height,
    );
    _caption(
      canvas,
      area,
      caption,
      ink,
      size.height * 0.13,
      fontFamily,
      align: hasShot ? TextAlign.left : TextAlign.center,
    );
    if (hasShot) {
      _device(
        canvas,
        Rect.fromLTWH(
          size.width * 0.63,
          size.height * 0.12,
          size.width * 0.27,
          size.height,
        ),
        shot,
        style.frame,
      );
    }
    return;
  }

  if (style.layout == ShotLayout.full) {
    if (shot != null) {
      _device(
        canvas,
        rect.deflate(size.width * 0.06),
        shot,
        style.frame,
        fit: true,
      );
    }
    return;
  }
  final top = style.layout == ShotLayout.captionTop;
  final band = size.height * 0.24;
  final captionArea = Rect.fromLTWH(
    size.width * 0.08,
    top ? 0 : size.height - band,
    size.width * 0.84,
    band,
  );
  _caption(canvas, captionArea, caption, ink, size.width * 0.085, fontFamily);
  if (shot == null) return;
  final width = size.width * 0.78;
  final height = width * shot.height / shot.width;
  final left = (size.width - width) / 2;
  canvas.save();
  canvas.clipRect(
    top
        ? Rect.fromLTRB(0, band, size.width, size.height)
        : Rect.fromLTRB(0, 0, size.width, size.height - band),
  );
  _device(
    canvas,
    top
        ? Rect.fromLTWH(left, band + size.width * 0.02, width, height)
        : Rect.fromLTWH(
            left,
            size.height - band - height - size.width * 0.02,
            width,
            height,
          ),
    shot,
    style.frame,
  );
  canvas.restore();
}

/// Fits the screenshot to [area]'s width, or inside it when [fit] is set.
void _device(
  Canvas canvas,
  Rect area,
  ui.Image shot,
  bool frame, {
  bool fit = false,
}) {
  final ratio = shot.height / shot.width;
  var width = area.width;
  if (fit && width * ratio > area.height) width = area.height / ratio;
  final screen = fit
      ? Rect.fromCenter(
          center: area.center,
          width: width,
          height: width * ratio,
        )
      : Rect.fromLTWH(area.left, area.top, width, width * ratio);
  final radius = Radius.circular(width * 0.09);
  final shape = RRect.fromRectAndRadius(screen, radius);
  if (frame) {
    canvas.drawRRect(
      shape.inflate(width * 0.025),
      Paint()..color = const Color(0xFF0B1513),
    );
  }
  canvas
    ..save()
    ..clipRRect(shape)
    ..drawImageRect(
      shot,
      Rect.fromLTWH(0, 0, shot.width.toDouble(), shot.height.toDouble()),
      screen,
      Paint()..filterQuality = FilterQuality.high,
    )
    ..restore();
}

void _caption(
  Canvas canvas,
  Rect area,
  String caption,
  Color color,
  double fontSize,
  String? fontFamily, {
  TextAlign align = TextAlign.center,
}) {
  if (caption.trim().isEmpty) return;
  TextPainter build(double size) => TextPainter(
    textDirection: TextDirection.ltr,
    textAlign: align,
    maxLines: 3,
    ellipsis: '…',
    text: TextSpan(
      text: caption.trim(),
      style: TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        height: 1.12,
        letterSpacing: -size * 0.018,
        fontWeight: FontWeight.w700,
        color: color,
      ),
    ),
  )..layout(minWidth: area.width, maxWidth: area.width);
  var painter = build(fontSize);
  // Long captions shrink before they are cut off.
  for (
    var size = fontSize * 0.88;
    painter.didExceedMaxLines && size > fontSize * 0.55;
    size *= 0.88
  ) {
    painter.dispose();
    painter = build(size);
  }
  painter.paint(canvas, Offset(area.left, area.center.dy - painter.height / 2));
  painter.dispose();
}
