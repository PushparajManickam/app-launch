import 'dart:convert';

import 'package:app_launch/core/constants/store_specs.dart';
import 'package:app_launch/core/services/raster.dart';
import 'package:app_launch/features/asset_validator/asset_rules.dart';
import 'package:app_launch/features/branding/icon_exporter.dart';
import 'package:app_launch/features/screenshot_studio/screenshot_painter.dart';
import 'package:app_launch/shared/models/icon_design.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// The studios must produce files that the validator accepts.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('icon zip passes the store rules', () async {
    final files = await buildIconFiles(
      IconDesign(kind: GlyphKind.image, imageBase64: base64Encode(png(40, 20))),
    );
    Verdict judge(String path, AssetKind kind) =>
        overall(validateAsset(ImageFacts.read(files[path]! as dynamic)!, kind));
    expect(
      judge('store/google-play-512.png', AssetKind.playIcon),
      Verdict.pass,
    );
    expect(
      judge('store/app-store-1024.png', AssetKind.appStoreIcon),
      Verdict.pass,
    );
    final layer = ImageFacts.read(
      files['android/res/mipmap-xxxhdpi/ic_launcher_foreground.png']!
          as dynamic,
    )!;
    expect((layer.width, layer.hasAlpha), (432, true));
    final contents = jsonDecode(
      utf8.decode(files['ios/AppIcon.appiconset/Contents.json']!),
    ) as Map;
    expect(
      files,
      contains(
        'ios/AppIcon.appiconset/${(contents['images'] as List).first['filename']}',
      ),
    );
  });

  test('every screenshot size passes the store rules', () async {
    final shot = await decodeImage(png(108, 192));
    const kinds = {
      'play-phone': AssetKind.playScreenshot,
      'play-tablet': AssetKind.playScreenshot,
      'play-feature': AssetKind.playFeature,
      'iphone-6-9': AssetKind.iphone69,
      'iphone-6-5': AssetKind.iphone65,
      'ipad-13': AssetKind.ipad13,
    };
    for (final size in storeSizes) {
      final bytes = await renderPng(
        size.width,
        size.height,
        (c, s) => paintShot(c, s, const ShotStyle(), 'Plan it', shot, null),
        opaque: true,
      );
      expect(
        overall(validateAsset(ImageFacts.read(bytes)!, kinds[size.id]!)),
        Verdict.pass,
        reason: size.id,
      );
    }
  });
}
