import 'dart:typed_data';

import '../../../core/browser/browser.dart';
import '../../../core/images/images.dart';
import '../../../core/theme/app_theme.dart';
import '../../project/domain/screenshots.dart';
import '../domain/screenshot_rules.dart';
import '../presentation/screenshot_art.dart';

/// The browser no longer has the capture of screenshot [number].
class LostCapture implements Exception {
  const LostCapture(this.number);

  /// Counts from 1, like the studio does.
  final int number;
}

/// A ZIP with one PNG at the exact [size] for each capture in [set].
/// [onProgress] gets the number of the file before it is drawn.
Future<Uint8List> exportScreenshots(
  AppTokens tokens,
  ScreenshotSize size,
  ScreenshotSet set,
  Browser browser, {
  required void Function(int file) onProgress,
}) async {
  final files = <String, Uint8List>{};
  for (final (i, shot) in set.shots.indexed) {
    final key = shot.captures[size];
    if (key == null) continue;
    final file = files.length + 1;
    onProgress(file);
    final bytes = await browser.readImage(key);
    if (bytes == null) throw LostCapture(i + 1);
    final capture = await decodeImage(bytes);
    final (:width, :height) = size.pixels;
    final image = await drawImage(
      width,
      height,
      (canvas) => ScreenshotArt(
        tokens,
        size,
        shot,
        capture,
      ).paint(canvas, width.toDouble()),
    );
    capture.dispose();
    files['screenshot-$file.png'] = await opaquePngOf(image, browser.deflate);
    image.dispose();
  }
  return zipFiles(files);
}
