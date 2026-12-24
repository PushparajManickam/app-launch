import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

enum Verdict { pass, warning, fail }

typedef Check = ({Verdict verdict, String message});

enum AssetKind {
  playIcon('Google Play icon'),
  playFeature('Google Play feature graphic'),
  playScreenshot('Google Play phone screenshot'),
  appStoreIcon('App Store icon'),
  iphone69('iPhone 6.9" screenshot'),
  iphone65('iPhone 6.5" screenshot'),
  ipad13('iPad 13" screenshot');

  const AssetKind(this.label);
  final String label;
}

/// Portrait sizes Apple accepts; landscape is the same pair reversed.
const _appleSizes = {
  AssetKind.iphone69: [(1260, 2736), (1290, 2796), (1320, 2868)],
  AssetKind.iphone65: [(1284, 2778), (1242, 2688)],
  AssetKind.ipad13: [(2064, 2752), (2048, 2732)],
};

/// What the file header says. Pixels are not decoded, so large files stay fast.
class ImageFacts {
  const ImageFacts({
    required this.width,
    required this.height,
    required this.format,
    required this.hasAlpha,
    required this.bytes,
  });
  final int width;
  final int height;

  /// 'PNG', 'JPEG' or 'other'.
  final String format;
  final bool hasAlpha;
  final int bytes;

  /// Null when the bytes are not a readable image.
  static ImageFacts? read(Uint8List bytes) {
    try {
      final decoder = img.findDecoderForData(bytes);
      final info = decoder?.startDecode(bytes);
      if (decoder == null || info == null || info.width < 1) return null;
      final png = info is img.PngInfo ? info : null;
      return ImageFacts(
        width: info.width,
        height: info.height,
        format: switch (decoder) {
          img.PngDecoder() => 'PNG',
          img.JpegDecoder() => 'JPEG',
          _ => 'other',
        },
        // PNG colour types 4 and 6 carry alpha; others may add a tRNS chunk.
        hasAlpha:
            png != null &&
            (png.colorType == 4 ||
                png.colorType == 6 ||
                png.transparency != null),
        bytes: bytes.length,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Best first guess, so most uploads need no manual choice.
AssetKind guessKind(ImageFacts f) {
  if (f.width == f.height) {
    return f.width > 512 ? AssetKind.appStoreIcon : AssetKind.playIcon;
  }
  if (f.width == 1024 && f.height == 500) return AssetKind.playFeature;
  for (final MapEntry(key: kind, value: sizes) in _appleSizes.entries) {
    if (_matchesAny(f, sizes)) return kind;
  }
  return AssetKind.playScreenshot;
}

bool _matchesAny(ImageFacts f, List<(int, int)> sizes) =>
    sizes.any((s) => (f.width, f.height) == s || (f.height, f.width) == s);

List<Check> validateAsset(ImageFacts f, AssetKind kind) {
  Check check(bool ok, String good, String bad, [Verdict no = Verdict.fail]) =>
      (verdict: ok ? Verdict.pass : no, message: ok ? good : bad);

  final size = '${f.width} × ${f.height}';
  Check exact(int w, int h) => check(
    f.width == w && f.height == h,
    'Size is $size',
    'Size is $size. Resize it to $w × $h.',
  );
  Check maxBytes(int limit, String label) => check(
    f.bytes <= limit,
    'File is under $label',
    'File is ${(f.bytes / 1024).ceil()} KB. The limit is $label.',
  );
  final photo = check(
    f.format != 'other',
    'Format is ${f.format}',
    'Save the file as PNG or JPEG.',
  );
  final opaque = check(
    !f.hasAlpha,
    'No transparency channel',
    'Remove the transparency (alpha) channel. The screenshot and icon '
        'studios export files without it.',
  );

  switch (kind) {
    case AssetKind.playIcon:
      return [
        exact(512, 512),
        check(f.format == 'PNG', 'Format is PNG', 'Save the file as PNG.'),
        check(
          f.hasAlpha,
          '32-bit PNG',
          'Google Play asks for a 32-bit PNG, and this one has no alpha '
              'channel.',
          Verdict.warning,
        ),
        maxBytes(1024 * 1024, '1024 KB'),
      ];
    case AssetKind.playFeature:
      return [exact(1024, 500), photo, opaque];
    case AssetKind.playScreenshot:
      final short = min(f.width, f.height), long = max(f.width, f.height);
      return [
        check(
          short >= 320 && long <= 3840,
          'Size is $size',
          'Size is $size. Each side must be 320 to 3840 pixels.',
        ),
        check(
          long <= short * 2.3,
          'Shape is within the 2.3 to 1 limit',
          'Too long and thin. The long side can be 2.3 times the short side.',
        ),
        check(
          (long / short - 16 / 9).abs() < 0.02,
          'Shape is 16:9 or 9:16',
          'Google Play asks for 9:16 or 16:9. Use 1080 × 1920 to be safe.',
          Verdict.warning,
        ),
        photo,
        opaque,
        maxBytes(8 * 1024 * 1024, '8 MB'),
      ];
    case AssetKind.appStoreIcon:
      return [
        exact(1024, 1024),
        check(f.format == 'PNG', 'Format is PNG', 'Save the file as PNG.'),
        opaque,
      ];
    case AssetKind.iphone69 || AssetKind.iphone65 || AssetKind.ipad13:
      final sizes = _appleSizes[kind]!;
      return [
        check(
          _matchesAny(f, sizes),
          'Size is $size',
          'Size is $size. Apple accepts '
              '${sizes.map((s) => '${s.$1} × ${s.$2}').join(', ')}, in '
              'either direction.',
        ),
        photo,
        opaque,
      ];
  }
}

Verdict overall(List<Check> checks) =>
    checks.map((c) => c.verdict).reduce((a, b) => a.index > b.index ? a : b);
