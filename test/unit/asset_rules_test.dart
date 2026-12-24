import 'dart:typed_data';

import 'package:app_launch/features/asset_validator/asset_rules.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../helpers.dart';

Verdict judge(Uint8List bytes, AssetKind kind) =>
    overall(validateAsset(ImageFacts.read(bytes)!, kind));

void main() {
  test('reads facts from real PNG and JPEG bytes', () {
    final p = ImageFacts.read(png(20, 10, alpha: true))!;
    expect((p.width, p.height, p.format, p.hasAlpha), (20, 10, 'PNG', true));
    expect(ImageFacts.read(png(20, 10))!.hasAlpha, isFalse);
    final j = ImageFacts.read(img.encodeJpg(img.Image(width: 8, height: 9)))!;
    expect((j.width, j.height, j.format, j.hasAlpha), (8, 9, 'JPEG', false));
  });

  test('broken files are reported, not thrown', () {
    expect(ImageFacts.read(Uint8List(0)), isNull);
    expect(ImageFacts.read(Uint8List.fromList([1, 2, 3, 4])), isNull);
    expect(ImageFacts.read(png(20, 10).sublist(0, 12)), isNull);
  });

  test('icons', () {
    expect(judge(png(512, 512, alpha: true), AssetKind.playIcon), Verdict.pass);
    expect(judge(png(512, 512), AssetKind.playIcon), Verdict.warning);
    expect(judge(png(1024, 1024), AssetKind.appStoreIcon), Verdict.pass);
    expect(
      judge(png(1024, 1024, alpha: true), AssetKind.appStoreIcon),
      Verdict.fail,
    );
  });

  test('screenshots', () {
    expect(judge(png(1080, 1920), AssetKind.playScreenshot), Verdict.pass);
    expect(judge(png(1080, 2400), AssetKind.playScreenshot), Verdict.warning);
    expect(judge(png(400, 1000), AssetKind.playScreenshot), Verdict.fail);
    expect(judge(png(300, 500), AssetKind.playScreenshot), Verdict.fail);
    expect(judge(png(1320, 2868), AssetKind.iphone69), Verdict.pass);
    expect(judge(png(2868, 1320), AssetKind.iphone69), Verdict.pass);
    expect(judge(png(1080, 1920), AssetKind.iphone69), Verdict.fail);
  });

  test('guesses what a file is for', () {
    AssetKind guess(int w, int h) => guessKind(ImageFacts.read(png(w, h))!);
    expect(guess(512, 512), AssetKind.playIcon);
    expect(guess(1024, 1024), AssetKind.appStoreIcon);
    expect(guess(1024, 500), AssetKind.playFeature);
    expect(guess(2752, 2064), AssetKind.ipad13);
    expect(guess(1080, 1920), AssetKind.playScreenshot);
  });
}
