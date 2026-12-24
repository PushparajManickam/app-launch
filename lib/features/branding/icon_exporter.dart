import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../core/services/raster.dart';
import '../../shared/models/icon_design.dart';
import 'icon_painter.dart';

const _densities = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};

String _hex(int argb) =>
    '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Every icon file an Android and iOS project needs, keyed by zip path.
Future<Map<String, List<int>>> buildIconFiles(IconDesign design) async {
  final logo = design.kind == GlyphKind.image && design.imageBase64 != null
      ? await decodeImage(base64Decode(design.imageBase64!))
      : null;

  Future<List<int>> icon(int px, {double radius = 0, bool opaque = false}) =>
      renderPng(px, px, (canvas, size) {
        if (radius > 0) {
          canvas.clipRRect(
            RRect.fromRectAndRadius(
              Offset.zero & size,
              ui.Radius.circular(px * radius),
            ),
          );
        }
        paintIcon(canvas, size, design, logo: logo);
      }, opaque: opaque);

  final files = <String, List<int>>{};
  try {
    const res = 'android/res';
    for (final MapEntry(key: name, value: factor) in _densities.entries) {
      final dir = '$res/mipmap-$name';
      final launcher = (48 * factor).round();
      files['$dir/ic_launcher.png'] = await icon(launcher, radius: 0.2);
      files['$dir/ic_launcher_round.png'] = await icon(launcher, radius: 0.5);
      final layer = (108 * factor).round();
      files['$dir/ic_launcher_foreground.png'] = await renderPng(
        layer,
        layer,
        (canvas, size) => paintIcon(
          canvas,
          size,
          design,
          logo: logo,
          background: false,
          glyphFactor: 72 / 108,
        ),
      );
    }
    const adaptive =
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@drawable/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        '</adaptive-icon>\n';
    files['$res/mipmap-anydpi-v26/ic_launcher.xml'] = utf8.encode(adaptive);
    files['$res/mipmap-anydpi-v26/ic_launcher_round.xml'] = utf8.encode(
      adaptive,
    );
    files['$res/drawable/ic_launcher_background.xml'] = utf8.encode(
      '<?xml version="1.0" encoding="utf-8"?>\n'
      '<shape xmlns:android="http://schemas.android.com/apk/res/android">\n'
      '    <gradient android:angle="270"\n'
      '        android:startColor="${_hex(design.background)}"\n'
      '        android:endColor="${_hex(design.backgroundEnd ?? design.background)}"/>\n'
      '</shape>\n',
    );

    final appStore = await icon(1024, opaque: true);
    files['ios/AppIcon.appiconset/AppIcon-1024.png'] = appStore;
    files['ios/AppIcon.appiconset/Contents.json'] = utf8.encode(
      const JsonEncoder.withIndent('  ').convert({
        'images': [
          {
            'filename': 'AppIcon-1024.png',
            'idiom': 'universal',
            'platform': 'ios',
            'size': '1024x1024',
          },
        ],
        'info': {'author': 'xcode', 'version': 1},
      }),
    );
    files['store/app-store-1024.png'] = appStore;
    files['store/google-play-512.png'] = await icon(512);
    files['README.txt'] = utf8.encode(_readme);
  } finally {
    logo?.dispose();
  }
  return files;
}

const _readme = '''
Where these files go

Android
  Copy the folders inside android/res into your app's res folder:
  android/app/src/main/res (Flutter, React Native) or app/src/main/res.
  Your manifest needs android:icon="@mipmap/ic_launcher" and
  android:roundIcon="@mipmap/ic_launcher_round".

iOS
  Replace AppIcon.appiconset in your asset catalog:
  ios/Runner/Assets.xcassets (Flutter) or <App>/Assets.xcassets.
  Xcode creates the smaller sizes from the single 1024 image.

Stores
  store/google-play-512.png goes to the Play Console store listing.
  The App Store takes its icon from your build. Keep
  store/app-store-1024.png for marketing use.
''';
