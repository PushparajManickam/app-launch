import 'dart:typed_data';
import 'dart:ui';

import '../../../core/images/images.dart';
import '../../../core/store_limits.dart';
import '../presentation/logo_art.dart';

abstract final class IconFiles {
  static const googlePlay = 'google-play-icon-512.png';
  static const appStore = 'app-store-icon-1024.png';
  static const foreground = 'android/ic_launcher_foreground.png';
  static const background = 'android/ic_launcher_background.png';
  static const monochrome = 'android/ic_launcher_monochrome.png';
}

/// The five PNG files of the icon set, by file name.
Future<Map<String, Uint8List>> drawIconFiles(
  LogoArt art,
  Future<Uint8List> Function(Uint8List bytes) deflate,
) async {
  // The symbol's box at 100% is as wide as the safe zone.
  final share = AdaptiveIcon.safeZone.value * art.size / 100;

  Future<Image> draw(
    int width,
    double shownDp, {
    bool background = false,
    bool symbol = true,
    Color? silhouette,
  }) => drawImage(width, width, (canvas) {
    final side = width.toDouble();
    if (background) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, side, side),
        Paint()..color = art.background,
      );
    }
    if (symbol) {
      art.paintSymbol(
        canvas,
        Offset(side / 2, side / 2),
        side * share / shownDp,
        silhouette: silhouette,
      );
    }
  });

  Future<Uint8List> png(Future<Image> drawing, {bool opaque = false}) async {
    final image = await drawing;
    final bytes = await (opaque ? opaquePngOf(image, deflate) : pngOf(image));
    image.dispose();
    return bytes;
  }

  final layer = AdaptiveIcon.layer.value;
  // The stores get what a launcher shows, as a full square. They round it.
  final visible = AdaptiveIcon.visible.value;
  return {
    IconFiles.googlePlay: await png(
      draw(PlayLimits.icon.value.width, visible, background: true),
    ),
    IconFiles.appStore: await png(
      draw(AppStoreLimits.icon.value.width, visible, background: true),
      opaque: true,
    ),
    IconFiles.foreground: await png(draw(AdaptiveIcon.pixels, layer)),
    IconFiles.background: await png(
      draw(AdaptiveIcon.pixels, layer, background: true, symbol: false),
    ),
    IconFiles.monochrome: await png(
      draw(AdaptiveIcon.pixels, layer, silhouette: art.tokens.ink),
    ),
  };
}
