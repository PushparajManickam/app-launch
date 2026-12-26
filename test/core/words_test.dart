import 'dart:io';

import 'package:app_launch/core/router/app_router.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

const _buttonNames = {
  'Overview',
  'Logo studio',
  'Screenshots',
  'Validator',
  'Release',
  'Checklist',
  'Google Play',
  'App Store',
  'Android',
  'iOS',
  'Circle',
  'Squircle',
  'Rounded',
};

/// Uses the real fonts, because the letters of the test font are all as wide
/// as they are high.
void main() {
  setUpAll(() async {
    for (final (family, file) in const [
      ('Gabarito', 'Gabarito.ttf'),
      ('Albert Sans', 'AlbertSans.ttf'),
      ('Fira Code', 'FiraCode.ttf'),
    ]) {
      final font = File('assets/fonts/$file').readAsBytes();
      await (FontLoader(
        family,
      )..addFont(font.then(ByteData.sublistView))).load();
    }
  });

  for (final width in [360.0, 390.0, 700.0, 768.0, 1024.0, 1440.0]) {
    testWidgets('no word is split in two at $width px', (tester) async {
      for (final route in [
        Routes.landing,
        Routes.setup,
        Routes.projects,
        Routes.overview,
        Routes.logo,
        Routes.screenshots,
        Routes.validator,
        Routes.release,
        Routes.checklist,
        '/no-such-page',
      ]) {
        await openApp(tester, route, saved: sample, width: width);
        expect(_split(tester), isEmpty, reason: route);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('no button name is split on a phone at 200%', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final width in [360.0, 390.0]) {
      for (final route in [
        Routes.landing,
        Routes.overview,
        Routes.logo,
        Routes.release,
      ]) {
        await openApp(tester, route, saved: sample, width: width);
        expect(
          _split(tester).intersection({
            ..._buttonNames,
            // Two cells of the table with the store limits.
            'Phone screenshots',
            'Short description, 80 characters',
          }),
          isEmpty,
          reason: '$route at $width',
        );
        await tester.pumpWidget(const SizedBox());
      }
    }
  });
}

/// The texts with a word that is wider than the text's place. A package ID has
/// no spaces, so it may break anywhere.
Set<String> _split(WidgetTester tester) => {
  for (final text in tester.renderObjectList<RenderParagraph>(
    find.byElementPredicate(
      (element) => element.renderObject is RenderParagraph,
    ),
  ))
    if (text.getMinIntrinsicWidth(double.infinity) > text.size.width + 0.5)
      text.text.toPlainText(),
}..remove(sample.packageId);
