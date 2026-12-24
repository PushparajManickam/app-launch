import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/raster.dart';
import '../../shared/models/icon_design.dart';

/// Symbols offered in the studio. Keys are saved in projects; do not rename.
const iconSymbols = <String, IconData>{
  'rocket': Icons.rocket_launch,
  'bolt': Icons.bolt,
  'heart': Icons.favorite,
  'star': Icons.star,
  'chat': Icons.chat_bubble,
  'camera': Icons.photo_camera,
  'music': Icons.music_note,
  'cart': Icons.shopping_cart,
  'book': Icons.menu_book,
  'map': Icons.place,
  'fitness': Icons.fitness_center,
  'food': Icons.restaurant,
  'wallet': Icons.account_balance_wallet,
  'calendar': Icons.calendar_month,
  'leaf': Icons.eco,
  'game': Icons.sports_esports,
};

/// Uploaded logo, decoded once per picture.
final logoImageProvider = FutureProvider.autoDispose.family<ui.Image, String>(
  (ref, data) => decodeImage(base64Decode(data)),
);

/// Draws the icon to fill [size]. [glyphFactor] shrinks the glyph for Android
/// adaptive layers, where only the middle 72 of 108 units are visible.
void paintIcon(
  Canvas canvas,
  Size size,
  IconDesign design, {
  ui.Image? logo,
  bool background = true,
  double glyphFactor = 1,
}) {
  final rect = Offset.zero & size;
  if (background) {
    final top = Color(design.background);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, [
          top,
          Color(design.backgroundEnd ?? design.background),
        ]),
    );
  }
  final box = size.width * design.scale * glyphFactor;
  if (design.kind == GlyphKind.image) {
    if (logo == null) return;
    final source = Size(logo.width.toDouble(), logo.height.toDouble());
    final fitted = applyBoxFit(BoxFit.contain, source, Size.square(box));
    canvas.drawImageRect(
      logo,
      Offset.zero & source,
      Rect.fromCenter(
        center: rect.center,
        width: fitted.destination.width,
        height: fitted.destination.height,
      ),
      Paint()..filterQuality = FilterQuality.high,
    );
    return;
  }
  final symbol = iconSymbols[design.symbol] ?? Icons.rocket_launch;
  final isSymbol = design.kind == GlyphKind.symbol;
  final painter = TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: isSymbol ? String.fromCharCode(symbol.codePoint) : design.letters,
      style: TextStyle(
        fontFamily: isSymbol ? symbol.fontFamily : letterFontFamily,
        package: isSymbol ? symbol.fontPackage : null,
        fontSize: box,
        height: 1,
        fontWeight: isSymbol ? null : FontWeight.w700,
        color: Color(design.foreground),
      ),
    ),
  )..layout();
  // Long letter pairs shrink to stay inside the glyph box.
  final fit = painter.width > box * 1.15 ? box * 1.15 / painter.width : 1.0;
  canvas
    ..save()
    ..translate(rect.center.dx, rect.center.dy)
    ..scale(fit);
  // Line boxes leave room for descenders, so centre letters by cap height.
  final top = isSymbol
      ? -painter.height / 2
      : box * 0.35 -
            painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
  painter.paint(canvas, Offset(-painter.width / 2, top));
  canvas.restore();
  painter.dispose();
}

/// Set from the loaded theme so exports use the same typeface as previews.
String? letterFontFamily;

enum IconMask {
  circle('Android circle', 0.5),
  squircle('iOS', 0.225),
  rounded('Google Play', 0.2);

  const IconMask(this.label, this.radius);
  final String label;
  final double radius;
}

class IconPreview extends ConsumerWidget {
  const IconPreview({
    super.key,
    required this.design,
    required this.size,
    this.mask = IconMask.squircle,
  });
  final IconDesign design;
  final double size;
  final IconMask mask;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = design.kind == GlyphKind.image ? design.imageBase64 : null;
    final logo = data == null ? null : ref.watch(logoImageProvider(data)).value;
    return Semantics(
      image: true,
      label: 'App icon preview, ${mask.label}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * mask.radius),
        child: CustomPaint(
          size: Size.square(size),
          painter: _IconPainter(design, logo),
        ),
      ),
    );
  }
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.design, this.logo);
  final IconDesign design;
  final ui.Image? logo;

  @override
  void paint(Canvas canvas, Size size) =>
      paintIcon(canvas, size, design, logo: logo);

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.design != design || old.logo != logo;
}
