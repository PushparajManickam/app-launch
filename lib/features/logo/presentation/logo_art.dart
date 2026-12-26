import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../core/colours.dart';
import '../../../core/images/images.dart';
import '../../../core/theme/app_theme.dart';
import '../../project/domain/backdrop.dart';
import '../../project/domain/logo.dart';
import '../../project/domain/project.dart';
import 'symbol_cubit.dart';

(Color background, Color symbol) logoColours(
  AppTokens t,
  Backdrop background,
) => switch (background) {
  Backdrop.violet => (t.violet, t.surface),
  Backdrop.lavender => (t.lavenderStrong, t.ink),
  Backdrop.white => (t.surface, t.violet),
  Backdrop.night => (t.ink, t.surface),
  Backdrop.lilac => (t.lilac, t.surface),
};

/// The same with the colours that the user chose freely.
(Color background, Color symbol) coloursOfLogo(AppTokens t, Logo logo) {
  final (background, symbol) = switch (logo.ownBackground) {
    null => logoColours(t, logo.background),
    final own => (own, readableOn(own)),
  };
  return (background, logo.ownInitials ?? symbol);
}

/// The main colours of the uploaded logo. An app with initials has the colours
/// of its icon instead.
List<Color> brandColours(AppTokens t, Project project, LogoPicture? picture) {
  final (background, symbol) = coloursOfLogo(t, project.logo);
  return project.logo.hasSymbol && (picture?.colours.isNotEmpty ?? false)
      ? picture!.colours
      : [background, symbol];
}

/// Draws the app's logo, on screen and in the exported files.
class LogoArt {
  LogoArt(this.tokens, Project project, ui.Image? symbol)
    : size = project.logo.size,
      initials = initialsOf(project.name),
      image = project.logo.hasSymbol ? symbol : null,
      background = coloursOfLogo(tokens, project.logo).$1,
      colour = coloursOfLogo(tokens, project.logo).$2;

  final AppTokens tokens;
  final int size;
  final String initials;
  final ui.Image? image;
  final Color background;
  final Color colour;

  /// Paints the symbol in a square box [width] wide around [centre]. With
  /// [silhouette], every visible part gets that one colour.
  void paintSymbol(
    Canvas canvas,
    Offset centre,
    double width, {
    Color? silhouette,
  }) {
    final image = this.image;
    if (image != null) {
      paintImage(
        canvas: canvas,
        rect: Rect.fromCenter(center: centre, width: width, height: width),
        image: image,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        colorFilter: silhouette == null
            ? null
            : ColorFilter.mode(silhouette, BlendMode.srcIn),
      );
      return;
    }
    const fontSize = 56.0;
    // From the font file. Centres the letters, not the line around them.
    const capitals = fontSize * 0.681;
    final text = TextPainter(
      text: TextSpan(
        text: initials,
        style: tokens
            .heading(
              fontSize,
              weight: FontWeight.w700,
              color: silhouette ?? colour,
            )
            .copyWith(letterSpacing: 0),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final baseline = text.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    // Wide initials shrink to 80% of the box.
    final scale = width / (text.width > 80 ? text.width / 0.8 : 100);
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..scale(scale);
    text
      ..paint(canvas, Offset(-text.width / 2, capitals / 2 - baseline))
      ..dispose();
    canvas.restore();
  }

  /// See `largestSafeSize`. Zero if there is nothing to see.
  Future<double> measureReach() async {
    const width = 200;
    final picture = await drawImage(
      width,
      width,
      (canvas) => paintSymbol(
        canvas,
        const Offset(width / 2, width / 2),
        width.toDouble(),
      ),
    );
    final pixels = (await picture.toByteData())!;
    picture.dispose();
    var farthest = 0.0;
    for (var y = 0; y < width; y++) {
      for (var x = 0; x < width; x++) {
        // Skips the faint edge that smoothing adds.
        if (pixels.getUint8((y * width + x) * 4 + 3) < 32) continue;
        final distance =
            (Offset(x + 0.5, y + 0.5) - const Offset(width / 2, width / 2))
                .distance;
        if (distance > farthest) farthest = distance;
      }
    }
    return farthest / width;
  }
}
