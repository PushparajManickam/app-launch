import 'dart:convert';

import 'package:app_launch/core/images/images.dart';
import 'package:app_launch/core/router/app_router.dart';
import 'package:app_launch/core/theme/app_theme.dart';
import 'package:app_launch/features/project/domain/backdrop.dart';
import 'package:app_launch/features/project/domain/screenshots.dart';
import 'package:app_launch/features/project/domain/shot_layout.dart';
import 'package:app_launch/features/screenshots/presentation/screenshot_art.dart';
import 'package:app_launch/features/screenshots/presentation/screenshot_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

const size = ScreenshotSize.playPhone;
const text = Color(0xFFFF0000), page = Color(0xFF00FF00);

/// Where the text and the capture are, in pixels of the exported file.
Future<({Rect text, Rect capture})> draw(
  ShotLayout layout, {
  String title = '',
  String caption = 'Hi',
}) async {
  final capture = await decodeImage(png(108, 192, colour: (0, 0, 255)));
  final picture = await drawImage(
    1080,
    1920,
    (canvas) => ScreenshotArt(
      const AppTokens(),
      size,
      Screenshot(
        background: Backdrop.violet,
        ownBackground: page,
        ownText: text,
        title: title,
        caption: caption,
        layout: layout,
      ),
      capture,
    ).paint(canvas, 1080),
  );
  final image = img.decodePng(await pngOf(picture))!;
  Rect where(bool Function(img.Pixel p) test) {
    var box = Rect.zero;
    for (final p in image) {
      if (!test(p)) continue;
      final dot = Rect.fromLTWH(p.x.toDouble(), p.y.toDouble(), 1, 1);
      box = box == Rect.zero ? dot : box.expandToInclude(dot);
    }
    return box;
  }

  return (
    text: where((p) => p.r > 200 && p.g < 50 && p.b < 50),
    capture: where((p) => p.b > 200 && p.r < 50 && p.g < 50),
  );
}

void main() {
  testWidgets('text and device go where the layout says', (tester) async {
    await tester.runAsync(() async {
      final usual = await draw(const ShotLayout());
      expect(usual.text.bottom, lessThan(usual.capture.top));

      final below = await draw(const ShotLayout(place: TextPlace.below));
      expect(below.text.top, greaterThan(below.capture.bottom));

      final center = await draw(const ShotLayout(side: TextSide.center));
      expect(center.text.center.dx, closeTo(540, 12));
      final right = await draw(const ShotLayout(side: TextSide.right));
      expect(right.text.left, greaterThan(center.text.left));

      final moved = await draw(
        const ShotLayout(device: (x: 10, y: -5), caption: (x: 20, y: 10)),
      );
      expect(moved.capture.left - usual.capture.left, closeTo(108, 2));
      expect(moved.capture.top - usual.capture.top, closeTo(-96, 2));
      expect(moved.text.left - usual.text.left, closeTo(216, 2));
      expect(moved.text.top - usual.text.top, closeTo(192, 2));

      final small = await draw(const ShotLayout(deviceSize: 50));
      expect(small.capture.width / usual.capture.width, closeTo(0.5, 0.02));

      // However far it is moved, the text stays in the picture.
      for (final far in [-maxShift, maxShift]) {
        final edge = await draw(ShotLayout(caption: (x: far, y: far)));
        expect(edge.text.width, closeTo(usual.text.width, 2));
        expect(edge.text.height, closeTo(usual.text.height, 2));
      }

      final both = await draw(const ShotLayout(), title: 'Hi');
      expect(both.text.height, greaterThan(usual.text.height));
    });
  });

  test('style is saved and copied, and changes the export', () {
    const plain = Screenshot(
      background: Backdrop.night,
      caption: 'One',
      captures: {size: 'a'},
    );
    // What an earlier version saved still counts as exported.
    const set = ScreenshotSet(shots: [plain, plain]);
    expect(set.designAt(size), '[["a","night","One"],["a","night","One"]]');

    final styled = set.withShot(
      0,
      plain
          .withBackground(Backdrop.night, own: page, shade: page)
          .withText(text)
          .copyWith(
            title: 'Big',
            layout: const ShotLayout(
              place: TextPlace.below,
              side: TextSide.right,
              title: (x: 1, y: 2),
              device: (x: -3, y: 4),
              deviceSize: 80,
            ),
          ),
    );
    expect(styled.designAt(size), isNot(set.designAt(size)));
    final json = jsonEncode(styled.toJson());
    final opened = ScreenshotSet.fromJson(
      jsonDecode(json) as Map<String, dynamic>,
    );
    expect(jsonEncode(opened.toJson()), json);

    final second = styled.withStyleOf(0).shots[1];
    expect(second.ownBackground, page);
    expect(second.ownText, text);
    expect(second.layout, styled.shots[0].layout);
    expect((second.title, second.caption), ('', 'One'));
  });

  test('a new background drops a text colour that cannot be read on it', () {
    final shot = const Screenshot(background: Backdrop.night)
        .withText(const Color(0xFFFFFFFF));
    const dark = Color(0xFF101010), pale = Color(0xFFFFFFE0);
    expect(
      shot.withBackground(Backdrop.night, own: dark, shade: dark).ownText,
      isNotNull,
    );
    expect(
      shot.withBackground(Backdrop.night, own: pale, shade: pale).ownText,
      isNull,
    );
  });

  for (final width in [390.0, 1440.0]) {
    testWidgets('the edited screenshot stays in view at $width px', (
      tester,
    ) async {
      final project = await openApp(
        tester,
        Routes.screenshots,
        saved: sample,
        width: width,
      );
      await tapText(tester, 'Below');
      final preview = find.byType(ScreenshotPreview).hitTestable();
      for (final slider in find.byType(Slider).evaluate().toList()) {
        await scrollTo(tester, find.byWidget(slider.widget));
        expect(preview, findsOneWidget);
        final shown = tester.getRect(preview);
        expect(shown.top, greaterThanOrEqualTo(0));
        expect(
          tester.getRect(find.byWidget(slider.widget)).top,
          greaterThanOrEqualTo(shown.bottom),
        );
      }
      expect(
        tester.widget<ScreenshotPreview>(preview).shot,
        project.state!.screenshots.shots.first,
      );

      // Going back up with the keyboard, the focus never hides behind it.
      final last = find.text('Use these colors and layout for all');
      Focus.of(tester.element(last)).requestFocus();
      await tester.pumpAndSettle();
      var checked = 0;
      while (preview.evaluate().length == 1) {
        final focus = FocusManager.instance.primaryFocus!;
        expect(
          focus.rect.top,
          greaterThanOrEqualTo(tester.getRect(preview).bottom),
          reason: '$focus',
        );
        checked++;
        FocusManager.instance.primaryFocus!.previousFocus();
        await tester.pumpAndSettle();
      }
      expect(checked, greaterThan(10));

      // Next to the full row, a second preview would only be in the way.
      await scrollTo(
        tester,
        find.text('Google Play phone', skipOffstage: false),
      );
      expect(preview, findsNWidgets(3));
    });

    testWidgets('the layout controls work at $width px', (tester) async {
      final project = await openApp(
        tester,
        Routes.screenshots,
        saved: sample,
        width: width,
      );
      Screenshot shot(int i) => project.state!.screenshots.shots[i];
      expect(find.text('Title, up or down', skipOffstage: false), findsNothing);
      final title = find.byType(TextField, skipOffstage: false).first;
      await scrollTo(tester, title);
      await tester.enterText(title, 'Hello');
      await tester.pumpAndSettle();
      expect(shot(0).title, 'Hello');

      await tapText(tester, 'Below');
      await tapText(tester, 'Center');
      for (final slider in find.byType(Slider).evaluate().toList()) {
        await scrollTo(tester, find.byWidget(slider.widget));
        await tester.tapAt(
          tester.getCenter(find.byWidget(slider.widget)) + const Offset(40, 0),
        );
        await tester.pumpAndSettle();
      }
      final layout = shot(0).layout;
      expect((layout.place, layout.side), (TextPlace.below, TextSide.center));
      expect(layout.title.x, greaterThan(0));
      expect(layout.title.y, greaterThan(0));
      expect(layout.device.x, greaterThan(0));
      expect(layout.device.y, greaterThan(0));
      expect(layout.deviceSize, greaterThan(100));

      await tapText(tester, 'Use these colors and layout for all');
      expect(shot(2).layout, layout);
      expect(shot(2).title, isEmpty);
      await tapText(tester, 'Reset layout');
      expect(shot(0).layout, const ShotLayout());
    });
  }
}
