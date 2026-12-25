import 'dart:typed_data';

import 'package:app_launch/core/router/app_router.dart';
import 'package:app_launch/core/theme/app_theme.dart';
import 'package:app_launch/features/logo/data/icon_export.dart';
import 'package:app_launch/features/logo/domain/safe_zone.dart';
import 'package:app_launch/features/logo/presentation/logo_art.dart';
import 'package:app_launch/features/project/domain/image_facts.dart';
import 'package:app_launch/features/project/domain/logo.dart';
import 'package:app_launch/features/project/domain/project.dart';
import 'package:app_launch/features/release/domain/release_steps.dart';
import 'package:app_launch/features/validator/data/image_inspector.dart';
import 'package:app_launch/features/validator/domain/asset_checks.dart';
import 'package:app_launch/features/validator/domain/image_rules.dart';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../helpers.dart';

/// A PNG of one solid colour, or clear with a solid circle in the middle.
Uint8List png(int width, int height, {bool alpha = false, bool dot = false}) {
  final image = img.Image(
    width: width,
    height: height,
    numChannels: alpha ? 4 : 3,
  );
  if (dot) {
    img.fillCircle(
      image,
      x: width ~/ 2,
      y: height ~/ 2,
      radius: width ~/ 4,
      color: img.ColorRgba8(200, 30, 30, 255),
    );
  }
  return img.encodePng(image);
}

void main() {
  const tokens = AppTokens();

  test('safe zone rule', () {
    expect(largestSafeSize(0.5), 100);
    // A square's corners reach half its diagonal.
    expect(largestSafeSize(0.7071), 70);
    expect(largestSafeSize(0.35), 140);
  });

  testWidgets('reach is measured from what is drawn', (tester) async {
    await tester.runAsync(() async {
      Future<double> reach(Uint8List bytes) async => LogoArt(
        tokens,
        sample.copyWith(logo: const Logo(hasSymbol: true)),
        await decodeImage(bytes),
      ).measureReach();
      expect(await reach(png(100, 100)), closeTo(0.70, 0.02));
      expect(
        await reach(png(100, 100, alpha: true, dot: true)),
        closeTo(0.25, 0.02),
      );
      expect(await reach(png(100, 100, alpha: true)), 0);
    });
  });

  testWidgets('image checks', (tester) async {
    await tester.runAsync(() async {
      Future<List<String>> fixes(ImageKind kind, Uint8List bytes) async =>
          kind.fixes((await inspectImage(bytes))!);

      expect(await fixes(ImageKind.playIcon, png(512, 512)), isEmpty);
      expect(
        await fixes(ImageKind.playIcon, png(512, 512, alpha: true)),
        isEmpty,
      );
      expect(await fixes(ImageKind.appStoreIcon, png(1024, 1024)), isEmpty);
      // An alpha channel fails even when every pixel is solid.
      final solid = img.Image(width: 1024, height: 1024, numChannels: 4)
        ..clear(img.ColorRgba8(1, 2, 3, 255));
      expect(await fixes(ImageKind.appStoreIcon, img.encodePng(solid)), [
        'Save it without transparency (no alpha channel).',
      ]);
      expect(await fixes(ImageKind.featureGraphic, png(1024, 512)), [
        'Make it 1024 × 500 px.',
      ]);
      final jpeg = img.encodeJpg(img.Image(width: 1024, height: 500));
      expect(await fixes(ImageKind.featureGraphic, jpeg), isEmpty);
      expect(
        await fixes(ImageKind.playIcon, jpeg),
        contains('Save it as a PNG.'),
      );

      expect(await inspectImage(Uint8List(0)), isNull);
      expect(await inspectImage(Uint8List.fromList('hello'.codeUnits)), isNull);
      expect(await inspectImage(png(64, 64).sublist(0, 30)), isNull);
    });
    ImageFacts icon(int bytes) => ImageFacts(
      width: 512,
      height: 512,
      bytes: bytes,
      png: true,
      alpha: false,
    );
    expect(ImageKind.playIcon.fixes(icon(1024 * 1024)), isEmpty);
    expect(ImageKind.playIcon.fixes(icon(1024 * 1024 + 1)), [
      'Make it 1024 KB or smaller.',
    ]);
  });

  test('a palette PNG with see-through colours counts as transparent', () {
    final palette = img.PaletteUint8(2, 4)
      ..setRgba(0, 0, 0, 0, 0)
      ..setRgba(1, 255, 0, 0, 255);
    final bytes = img.encodePng(
      img.Image(
        width: 8,
        height: 8,
        numChannels: 4,
        withPalette: true,
        palette: palette,
      ),
    );
    expect(bytes[25], 3, reason: 'colour type 3 is a palette');
    return expectLater(
      inspectImage(bytes).then((facts) => facts!.alpha),
      completion(isTrue),
    );
  });

  test('validator rows use step ids that exist', () {
    final done = {
      for (final store in Store.values)
        for (final step in releaseSteps(store, sample)) step.id,
    };
    final checks = [
      for (final store in Store.values)
        ...assetChecks(store, sample.copyWith(done: done)),
    ];
    expect(checks, hasLength(12));
    for (final asset in ['App bundle', 'Version number']) {
      expect(checks.firstWhere((c) => c.asset == asset).fix, isNull);
    }
  });

  testWidgets('exported files have the exact sizes and no wrong alpha', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final art = LogoArt(
        tokens,
        sample.copyWith(logo: const Logo(hasSymbol: true)),
        await decodeImage(png(200, 200, alpha: true, dot: true)),
      );
      final zip = ZipDecoder().decodeBytes(zipFiles(await drawIconFiles(art)));
      img.Image open(String name) =>
          img.decodePng(zip.findFile(name)!.readBytes()!)!;
      expect(zip.files, hasLength(5));

      final play = open(IconFiles.googlePlay);
      expect((play.width, play.height), (512, 512));
      final apple = open(IconFiles.appStore);
      expect((apple.width, apple.height, apple.numChannels), (1024, 1024, 3));
      // The full square is filled: violet corner, red symbol.
      expect(apple.getPixel(0, 0).toList(), [0x5B, 0x3F, 0xB8]);
      expect(apple.getPixel(512, 512).r, 200);

      final front = open(IconFiles.foreground);
      final back = open(IconFiles.background);
      final themed = open(IconFiles.monochrome);
      for (final layer in [front, back, themed]) {
        expect((layer.width, layer.height), (432, 432));
      }
      expect(front.getPixel(0, 0).a, 0);
      expect(back.getPixel(0, 0).a, 255);
      expect(themed.getPixel(0, 0).a, 0);
      expect({
        for (final pixel in themed)
          if (pixel.a == 255) (pixel.r, pixel.g, pixel.b),
      }, hasLength(1));
    });
  });

  testWidgets('exporting completes the Brand stage until the design changes', (
    tester,
  ) async {
    final browser = FakeBrowser();
    final project = await openApp(
      tester,
      Routes.logo,
      saved: sample,
      browser: browser,
    );
    expect(find.text('Not exported yet'), findsOneWidget);
    await tapAndWait(
      tester,
      'Export icon set',
      () => project.state!.iconsExported,
    );
    expect(browser.downloads.keys, ['kolamdaily-icons.zip']);
    expect(find.text('Exported 5 files'), findsOneWidget);
    expect(project.state!.images.keys, {
      ImageKind.playIcon,
      ImageKind.appStoreIcon,
    });

    await tapText(tester, 'Overview');
    expect(find.text('All 5 files exported'), findsOneWidget);
    // Five files and the store icon check.
    expect(find.text('17 checks left for Google Play'), findsOneWidget);

    await tapText(tester, 'Logo studio');
    await tester.tap(find.bySemanticsLabel('Night'));
    await tester.pumpAndSettle();
    expect(project.state!.logo.background, LogoBackground.night);
    expect(find.text('Not exported yet'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Night')),
      isSemantics(label: 'Night', isButton: true, isSelected: true),
    );
  });

  testWidgets('an uploaded symbol is stored, sized and warned about', (
    tester,
  ) async {
    final browser = FakeBrowser()
      ..file = (name: 'logo.png', bytes: png(80, 80));
    final project = await openApp(
      tester,
      Routes.logo,
      saved: sample,
      browser: browser,
      width: 390,
    );
    await tapAndWait(
      tester,
      'Upload a PNG',
      () => find.textContaining('plain square').evaluate().isNotEmpty,
    );
    expect(project.state!.logo.hasSymbol, isTrue);
    expect(project.state!.logo.size, 70);
    expect(browser.images, hasLength(1));

    await project.save(
      project.state!.copyWith(logo: project.state!.logo.copyWith(size: 75)),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Bring it to 70% or less'), findsOneWidget);

    browser.file = (name: 'notes.png', bytes: Uint8List(9));
    await tapAndWait(
      tester,
      'Replace PNG',
      () => find.textContaining('is not a PNG').evaluate().isNotEmpty,
    );
    expect(project.state!.logo.hasSymbol, isTrue);

    await tapText(tester, 'Use initials');
    expect(project.state!.logo.hasSymbol, isFalse);
    expect(browser.images, isEmpty);
  });

  testWidgets('a lost picture is reported and cannot be exported', (
    tester,
  ) async {
    final browser = FakeBrowser();
    final project = await openApp(
      tester,
      Routes.logo,
      saved: sample.copyWith(logo: const Logo(hasSymbol: true)),
      browser: browser,
    );
    expect(find.textContaining('no longer in this browser'), findsOneWidget);
    await tapText(tester, 'Export icon set');
    expect(browser.downloads, isEmpty);
    await tapText(tester, 'Use initials');
    expect(project.state!.logo.hasSymbol, isFalse);
  });

  testWidgets('a browser without picture storage says so, and can still '
      'delete the project', (tester) async {
    final browser = FakeBrowser()
      ..broken = true
      ..file = (name: 'logo.png', bytes: png(80, 80));
    final project = await openApp(
      tester,
      Routes.logo,
      saved: sample,
      browser: browser,
    );
    await tapAndWait(
      tester,
      'Upload a PNG',
      () => find.textContaining('could not be saved').evaluate().isNotEmpty,
    );
    expect(project.state!.logo.hasSymbol, isFalse);
    await tapText(tester, 'Overview');
    await tapText(tester, 'Delete project');
    await tester.tap(find.text('Delete project').last);
    await tester.pumpAndSettle();
    expect(project.state, isNull);
  });

  testWidgets('deleting the project deletes its picture', (tester) async {
    final browser = FakeBrowser()..images['symbol'] = png(80, 80);
    final project = await openApp(
      tester,
      Routes.overview,
      saved: sample.copyWith(logo: const Logo(hasSymbol: true)),
      browser: browser,
    );
    await tapText(tester, 'Delete project');
    await tester.tap(find.text('Delete project').last);
    await tester.pumpAndSettle();
    expect(project.state, isNull);
    expect(browser.images, isEmpty);
  });

  testWidgets('validator checks a file, explains it and filters the rows', (
    tester,
  ) async {
    final browser = FakeBrowser()
      ..file = (name: 'banner.png', bytes: png(1024, 512));
    final project = await openApp(
      tester,
      Routes.validator,
      saved: sample.copyWith(stores: {Store.googlePlay}),
      browser: browser,
    );
    expect(find.text('5 checks need a fix'), findsOneWidget);
    await tester.tap(find.text('Google Play icon, 512 × 512'));
    await tester.pumpAndSettle();
    expect(find.text('App Store icon, 1024 × 1024'), findsNothing);
    await tester.tap(find.text('Feature graphic, 1024 × 500').last);
    await tester.pumpAndSettle();

    await tapAndWait(
      tester,
      'Choose image',
      () => project.state!.images.isNotEmpty,
    );
    expect(find.textContaining('banner.png needs a fix'), findsOneWidget);
    expect(find.text('Make it 1024 × 500 px.'), findsOneWidget);

    browser.file = (name: 'banner.png', bytes: png(1024, 500));
    await tapAndWait(
      tester,
      'Choose image',
      () => find.text('banner.png passes.').evaluate().isNotEmpty,
    );
    expect(find.text('4 checks need a fix'), findsOneWidget);
    await tapText(tester, 'Needs a fix, 4');
    expect(find.text('App name'), findsNothing);
    expect(find.text('Short description'), findsOneWidget);

    browser.file = (name: 'notes.txt', bytes: Uint8List(9));
    await tapAndWait(
      tester,
      'Choose image',
      () => find.textContaining('could not be read').evaluate().isNotEmpty,
    );
    // An unreadable file does not replace the last good result.
    expect(project.state!.images[ImageKind.featureGraphic]!.height, 500);
  });
}
