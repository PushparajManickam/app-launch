import 'dart:typed_data';

import 'package:app_launch/core/colours.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

const samples = [
  Color(0xFFFFFFFF),
  Color(0xFF000000),
  Color(0xFF808080),
  Color(0xFF767676),
  Color(0xFFE53935),
  Color(0xFFFFEB3B),
  Color(0xFF1E88E5),
  Color(0xFF5B3FB8),
];

void main() {
  test('contrast and codes', () {
    expect(contrastOf(samples[0], samples[1]), closeTo(21, 0.01));
    expect(contrastText(4.49), '4.4:1');
    expect(parseHex(' 5b3fb8 '), const Color(0xFF5B3FB8));
    expect(parseHex('#53B'), const Color(0xFF5533BB));
    for (final wrong in ['', '#12', 'violet', '#12345G', '#12345678']) {
      expect(parseHex(wrong), isNull, reason: wrong);
    }
    for (final colour in samples) {
      expect(parseHex(hexOf(colour)), colour);
    }
  });

  test('every suggestion can be seen', () {
    for (final main in samples) {
      final brand = [main, samples[4]];
      expect(
        contrastOf(readableOn(main), main),
        greaterThanOrEqualTo(readableContrast),
      );
      final backgrounds = iconBackgrounds(brand);
      expect(backgrounds.length, greaterThan(1), reason: hexOf(main));
      for (final colour in backgrounds) {
        expect(contrastOf(colour, main), greaterThanOrEqualTo(3));
      }
      expect(screenshotBackgrounds(brand).first, main);
      for (final background in screenshotBackgrounds(brand)) {
        for (final text in textColours(background, brand)) {
          expect(
            contrastOf(text, background),
            greaterThanOrEqualTo(readableContrast),
            reason: '${hexOf(text)} on ${hexOf(background)}',
          );
        }
      }
    }
  });

  test('the brand colour comes before white, and clear pixels are ignored', () {
    final rgba = Uint8List.fromList([
      for (var i = 0; i < 60; i++) ...[255, 255, 255, 255],
      for (var i = 0; i < 40; i++) ...[229, 57, 53, 255],
      for (var i = 0; i < 500; i++) ...[0, 0, 0, 0],
      0, 255, 0, 255, // too few to matter
    ]);
    expect(dominantColours(rgba), const [Color(0xFFE53935), Color(0xFFFFFFFF)]);
    expect(dominantColours(Uint8List(40)), isEmpty);
  });
}
