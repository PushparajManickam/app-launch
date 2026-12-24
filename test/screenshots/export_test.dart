import 'dart:math';
import 'dart:typed_data';

import 'package:app_launch/core/images/images.dart';
import 'package:app_launch/core/theme/app_theme.dart';
import 'package:app_launch/features/project/domain/backdrop.dart';
import 'package:app_launch/features/project/domain/screenshots.dart';
import 'package:app_launch/features/screenshots/data/screenshot_export.dart';
import 'package:app_launch/features/screenshots/domain/screenshot_rules.dart';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../helpers.dart';

void main() {
  testWidgets('an opaque PNG keeps every pixel', (tester) async {
    await tester.runAsync(() async {
      final random = Random(7);
      final source = img.Image(width: 37, height: 23);
      for (final pixel in source) {
        pixel.setRgb(
          random.nextInt(256),
          random.nextInt(256),
          random.nextInt(256),
        );
      }
      final file = await opaquePngOf(
        await decodeImage(img.encodePng(source)),
        FakeBrowser().deflate,
      );
      final copy = img.decodePng(file)!;
      expect((copy.width, copy.height, copy.numChannels), (37, 23, 3));
      expect(copy.toUint8List(), source.toUint8List());
    });
  });

  testWidgets('a wide picture is scaled down, a small one is not', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final wide = await decodeImage(png(1000, 500), maxWidth: 200);
      expect((wide.width, wide.height), (200, 100));
      final small = await decodeImage(png(100, 50), maxWidth: 200);
      expect((small.width, small.height), (100, 50));
    });
  });

  for (final (size, width, height) in [
    (ScreenshotSize.playPhone, 1080, 1920),
    (ScreenshotSize.iphone, 1320, 2868),
    (ScreenshotSize.ipad, 2064, 2752),
  ]) {
    testWidgets('${size.label} files are exactly $width x $height', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final browser = FakeBrowser()
          ..images['a'] = png(108, 240, colour: (200, 30, 30))
          ..images['b'] = png(300, 200, colour: (30, 200, 30));
        final progress = <int>[];
        final zip = await exportScreenshots(
          const AppTokens(),
          size,
          ScreenshotSet(
            shots: [
              Screenshot(
                background: Backdrop.violet,
                caption: 'Draw a new kolam every morning',
                captures: {size: 'a'},
              ),
              const Screenshot(background: Backdrop.night),
              Screenshot(background: Backdrop.lilac, captures: {size: 'b'}),
            ],
          ),
          browser,
          onProgress: progress.add,
        );
        expect(progress, [1, 2]);

        final files = ZipDecoder().decodeBytes(zip).files;
        expect(files.map((f) => f.name), [
          'screenshot-1.png',
          'screenshot-2.png',
        ]);
        final [first, second] = [
          for (final file in files) img.decodePng(file.readBytes()!)!,
        ];
        for (final image in [first, second]) {
          expect((image.width, image.height), (width, height));
          expect(image.numChannels, 3, reason: 'no alpha channel');
        }
        // Background in the corners, capture inside the device.
        expect(first.getPixel(0, 0).toList(), [0x5B, 0x3F, 0xB8]);
        expect(first.getPixel(width ~/ 2, height * 3 ~/ 4).toList(), [
          200,
          30,
          30,
        ]);
        expect(second.getPixel(0, height - 1).toList(), [0x76, 0x57, 0xCF]);
        expect(second.getPixel(width ~/ 2, height ~/ 2).toList(), [
          30,
          200,
          30,
        ]);
      });
    });
  }

  testWidgets('a lost capture stops the export and says which one', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final browser = FakeBrowser()..images['a'] = png(108, 240);
      await expectLater(
        exportScreenshots(
          const AppTokens(),
          ScreenshotSize.playPhone,
          const ScreenshotSet(
            shots: [
              Screenshot(
                background: Backdrop.violet,
                captures: {ScreenshotSize.playPhone: 'a'},
              ),
              Screenshot(background: Backdrop.violet),
              Screenshot(
                background: Backdrop.violet,
                captures: {ScreenshotSize.playPhone: 'gone'},
              ),
            ],
          ),
          browser,
          onProgress: (_) {},
        ),
        throwsA(isA<LostCapture>().having((lost) => lost.number, 'number', 3)),
      );
    });
  });

  test('a ZIP stores PNGs without squeezing them again', () {
    final bytes = Uint8List(5000);
    expect(zipFiles({'a.png': bytes}).length, greaterThan(5000));
  });
}
