import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/painting.dart';

/// WCAG contrast that text of a normal size needs.
/// https://www.w3.org/TR/WCAG22/#contrast-minimum
const readableContrast = 4.5;

/// WCAG contrast that large text and symbols need.
const visibleContrast = 3.0;

const _white = Color(0xFFFFFFFF);
const _ink = Color(0xFF2A1F4A);
const _black = Color(0xFF000000);

/// From 1, the same, to 21, black on white.
double contrastOf(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

/// Like "4.5:1". Rounded down, so that it never promises too much.
String contrastText(double contrast) =>
    '${((contrast * 10).floor() / 10).toStringAsFixed(1)}:1';

/// Like "#5B3FB8".
String hexOf(Color colour) =>
    '#${(colour.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}'
        .toUpperCase();

final _hex = RegExp(r'^#?([0-9a-fA-F]{6}|[0-9a-fA-F]{3})$');

/// Null if [text] is not a colour like "#5B3FB8", "5b3fb8" or "#53B".
Color? parseHex(String text) {
  var digits = _hex.firstMatch(text.trim())?.group(1);
  if (digits == null) return null;
  if (digits.length == 3) digits = digits.split('').map((d) => d * 2).join();
  return Color(0xFF000000 | int.parse(digits, radix: 16));
}

/// Reads a colour that was saved with [hexOf]. Null if there is none.
/// Throws if it is something else.
Color? colourFrom(Object? json) =>
    json == null ? null : parseHex(json as String)!;

/// Null if [text] cannot be read on [background].
Color? keepIfReadable(Color? text, Color background) =>
    text != null && contrastOf(text, background) >= readableContrast
    ? text
    : null;

/// White or a dark colour, whichever can be read on [background].
Color readableOn(Color background) => [_white, _ink].firstWhere(
  (colour) => contrastOf(colour, background) >= readableContrast,
  // One of white and black always has at least 4.5:1.
  orElse: () => _black,
);

/// The main colours of a picture, the most important one first.
///
/// [rgba] has four bytes for each pixel, with the colours multiplied by their
/// transparency, as Flutter gives them. See-through pixels do not count.
List<Color> dominantColours(Uint8List rgba, {int most = 4}) {
  // Similar shades share a box of 32 levels on each channel, which counts how
  // often it has each exact colour.
  final boxes = <int, Map<int, int>>{};
  var solid = 0;
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    final alpha = rgba[i + 3];
    if (alpha < 200) continue;
    solid++;
    int channel(int at) => math.min(255, (rgba[i + at] * 255 / alpha).round());
    final r = channel(0), g = channel(1), b = channel(2);
    final box = boxes.putIfAbsent(
      (r >> 5) << 6 | (g >> 5) << 3 | b >> 5,
      () => {},
    );
    box.update(r << 16 | g << 8 | b, (count) => count + 1, ifAbsent: () => 1);
  }
  final ranked = <({Color colour, double weight})>[];
  for (final box in boxes.values) {
    final count = box.values.reduce((a, b) => a + b);
    // Leaves out the few pixels where two colours blend.
    if (count < solid * 0.02) continue;
    // The most frequent colour, not the average, so that a flat logo gives
    // exactly its own colour.
    final top = box.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    final colour = Color(0xFF000000 | top);
    // A brand is known by its hue more than by its black or white.
    ranked.add((colour: colour, weight: count * (0.2 + _chroma(colour))));
  }
  ranked.sort((a, b) => b.weight.compareTo(a.weight));
  return _distinct(ranked.map((entry) => entry.colour)).take(most).toList();
}

/// Backgrounds on which a logo with these [brand] colours stands out.
List<Color> iconBackgrounds(List<Color> brand) {
  final main = brand.first;
  return _distinct([..._shadesOf(main), _white, ...brand.skip(1), _black])
      .where((c) => contrastOf(c, main) >= visibleContrast)
      .take(5)
      .toList();
}

/// Screenshot backgrounds that go with these [brand] colours.
List<Color> screenshotBackgrounds(List<Color> brand) =>
    _distinct([...brand.take(3), ..._shadesOf(brand.first)]).take(6).toList();

/// Colours for text on [background] that can be read well.
List<Color> textColours(Color background, List<Color> brand) => _distinct([
  readableOn(background),
  for (final colour in [...brand, _opposite(brand.first)])
    _untilReadable(colour, background),
]).take(5).toList();

/// Pale and dark versions of [main] and of the hue across the colour wheel.
List<Color> _shadesOf(Color main) {
  final hsl = HSLColor.fromColor(main);
  // Black, white and grey have no hue of their own, but go with any.
  if (_isGrey(main)) {
    return const [
      Color(0xFFF1F3F5),
      Color(0xFF1D4ED8),
      Color(0xFF0F766E),
      Color(0xFFFFD166),
      Color(0xFF1B1F24),
    ];
  }
  Color shade(double hue, double saturation, double lightness) =>
      HSLColor.fromAHSL(1, hue % 360, saturation, lightness).toColor();
  final saturation = hsl.saturation.clamp(0.3, 0.7);
  return [
    shade(hsl.hue, saturation, 0.93),
    shade(hsl.hue, saturation, 0.14),
    shade(hsl.hue + 180, saturation, 0.9),
    shade(hsl.hue + 180, saturation, 0.18),
  ];
}

Color _opposite(Color colour) {
  final hsl = HSLColor.fromColor(colour);
  return hsl.withHue((hsl.hue + 180) % 360).toColor();
}

bool _isGrey(Color colour) => _chroma(colour) < 0.08;

/// From 0, a grey, to 1, a pure colour.
double _chroma(Color colour) {
  final rgb = [colour.r, colour.g, colour.b];
  return rgb.reduce(math.max) - rgb.reduce(math.min);
}

/// Makes [colour] lighter or darker until it can be read on [background].
Color _untilReadable(Color colour, Color background) {
  final step = contrastOf(_white, background) >= readableContrast ? 1 : -1;
  final hsl = HSLColor.fromColor(colour);
  for (var i = 0; i <= 50; i++) {
    final lightness = (hsl.lightness + step * i * 0.02).clamp(0.0, 1.0);
    final shade = hsl.withLightness(lightness).toColor();
    if (contrastOf(shade, background) >= readableContrast) return shade;
  }
  return readableOn(background);
}

/// Leaves out each colour that looks almost like one before it.
Iterable<Color> _distinct(Iterable<Color> colours) {
  final kept = <Color>[];
  for (final colour in colours) {
    final isNew = kept.every(
      (other) =>
          (colour.r - other.r).abs() +
              (colour.g - other.g).abs() +
              (colour.b - other.b).abs() >
          0.2,
    );
    if (isNew) kept.add(colour);
  }
  return kept;
}
