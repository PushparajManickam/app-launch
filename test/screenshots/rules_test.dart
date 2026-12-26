import 'dart:convert';
import 'dart:ui' show Color;

import 'package:app_launch/features/dashboard/domain/readiness.dart';
import 'package:app_launch/features/project/domain/backdrop.dart';
import 'package:app_launch/features/project/domain/project.dart';
import 'package:app_launch/features/project/domain/screenshots.dart';
import 'package:app_launch/features/screenshots/domain/device_layout.dart';
import 'package:app_launch/features/screenshots/domain/screenshot_rules.dart';
import 'package:app_launch/features/validator/domain/asset_checks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// [count] screenshots with captures at [size], exported if [exported].
ScreenshotSet filled(ScreenshotSize size, int count, {bool exported = false}) {
  final set = const ScreenshotSet().withCaptures(size, [
    for (var i = 0; i < count; i++) '${size.name}-$i',
  ], at: 0);
  return exported ? export(set, size) : set;
}

ScreenshotSet export(ScreenshotSet set, ScreenshotSize size) =>
    set.markExported(size, set.designAt(size));

void main() {
  test('an older project starts with three empty screenshots', () {
    final old = Project.fromJson(const {
      'name': 'Kolam Daily',
      'packageId': 'com.example.kolamdaily',
      'stores': ['googlePlay'],
      'ready': <String>[],
    });
    final shots = old.screenshots.shots;
    expect(shots.map((s) => s.background), [
      Backdrop.violet,
      Backdrop.lavender,
      Backdrop.night,
    ]);
    expect(shots.every((s) => s.caption.isEmpty && s.captures.isEmpty), isTrue);
  });

  test('the set survives saving', () {
    final set = filled(
      ScreenshotSize.iphone,
      2,
      exported: true,
    ).copyWith(iphoneOnly: true);
    final saved = sample.copyWith(
      screenshots: set.withShot(
        1,
        set.shots[1]
            .withBackground(Backdrop.white, shade: const Color(0xFFFFFFFF))
            .copyWith(caption: 'Trace "it"'),
      ),
    );
    final opened = Project.fromJson(
      jsonDecode(jsonEncode(saved.toJson())) as Map<String, dynamic>,
    );
    expect(opened.toJson(), saved.toJson());
    expect(opened.screenshots.shots[1].caption, 'Trace "it"');
    expect(opened.screenshots.iphoneOnly, isTrue);
  });

  test('captures go to the chosen screenshot, then empty ones, then new', () {
    const size = ScreenshotSize.playPhone;
    final set = const ScreenshotSet().withCaptures(size, [
      'a',
      'b',
      'c',
      'd',
    ], at: 1);
    expect([for (final s in set.shots) s.captures[size]], ['b', 'a', 'c', 'd']);
    // The other sizes still have none.
    expect(set.readyAt(ScreenshotSize.iphone), isEmpty);
    // A screenshot that has a capture gets the new one instead.
    expect(set.withCaptures(size, ['e'], at: 1).shots[1].captures[size], 'e');
  });

  test('a change resets the export of the sizes that show it', () {
    const play = ScreenshotSize.playPhone, iphone = ScreenshotSize.iphone;
    final both = filled(play, 2).withCaptures(iphone, ['x'], at: 0);
    final set = export(export(both, play), iphone);
    expect((set.exportedAt(play), set.exportedAt(iphone)), (2, 1));

    // The second screenshot has no iPhone capture, so that export still holds.
    final edited = set.withShot(1, set.shots[1].copyWith(caption: 'New'));
    expect((edited.exportedAt(play), edited.exportedAt(iphone)), (0, 1));
    // Putting it back makes the exported files right again.
    expect(edited.withShot(1, set.shots[1]).exportedAt(play), 2);
    expect(const ScreenshotSet().exportedAt(play), 0);
  });

  test('the validator counts exported screenshots', () {
    AssetCheck row(Store store, String asset, ScreenshotSet set) => assetChecks(
      store,
      sample.copyWith(screenshots: set),
    ).firstWhere((check) => check.asset == asset);

    const size = ScreenshotSize.playPhone;
    AssetCheck play(ScreenshotSet set) =>
        row(Store.googlePlay, 'Phone screenshots', set);
    expect(play(const ScreenshotSet()).found, 'None');
    expect(play(const ScreenshotSet()).fix, 'Add at least 2');
    expect(play(filled(size, 1, exported: true)).fix, 'Add at least 2');
    expect(play(filled(size, 2)).found, '2 not exported yet');
    expect(play(filled(size, 2)).fix, 'Export them in the screenshot studio');
    expect(play(filled(size, 2, exported: true)).found, '2 at 1080 × 1920 px');
    expect(play(filled(size, 2, exported: true)).fix, isNull);
    expect(play(filled(size, 8, exported: true)).fix, isNull);

    const iphone = 'iPhone 6.9 inch screenshots';
    expect(
      row(Store.appStore, iphone, filled(size, 3, exported: true)).fix,
      'Add at least 1',
    );
    expect(
      row(
        Store.appStore,
        iphone,
        filled(ScreenshotSize.iphone, 1, exported: true),
      ).fix,
      isNull,
    );
  });

  test('iPad screenshots are needed unless the app is for iPhone only', () {
    AssetCheck ipad(ScreenshotSet set) => assetChecks(
      Store.appStore,
      sample.copyWith(screenshots: set),
    ).firstWhere((check) => check.asset == 'iPad 13 inch screenshots');
    expect(
      ipad(const ScreenshotSet()).fix,
      'Add at least 1, or say that the app is for iPhone only',
    );
    expect(ipad(filled(ScreenshotSize.ipad, 1, exported: true)).fix, isNull);
    final skipped = ipad(const ScreenshotSet(iphoneOnly: true));
    expect((skipped.found, skipped.fix), ('Not needed', null));
  });

  test('the dashboard asks for each missing set', () {
    List<Task> tasks(Store store, ScreenshotSet set) => Readiness(
      sample.copyWith(screenshots: set),
      store,
    ).tasks.where((task) => task.size != null).toList();

    final play = tasks(Store.googlePlay, const ScreenshotSet()).single;
    expect(play.title, 'Make phone screenshots');
    expect(play.why, 'None uploaded yet. You need at least 2, and can have 8.');
    expect(
      tasks(Store.googlePlay, filled(ScreenshotSize.playPhone, 3)).single.why,
      '3 are ready to export.',
    );
    expect(
      tasks(Store.googlePlay, filled(ScreenshotSize.playPhone, 1)).single.why,
      'You have 1, and need at least 2.',
    );
    expect(tasks(Store.appStore, const ScreenshotSet()).map((t) => t.title), [
      'Make 6.9 inch iPhone screenshots',
      'Make 13 inch iPad screenshots',
    ]);
    expect(
      tasks(
        Store.appStore,
        filled(
          ScreenshotSize.iphone,
          1,
          exported: true,
        ).copyWith(iphoneOnly: true),
      ),
      isEmpty,
    );
  });

  test('the device keeps to the margins and shows most of the capture', () {
    for (final size in ScreenshotSize.values) {
      final page = size.pixels;
      for (final capture in const [
        (width: 1080, height: 1920),
        (width: 1080, height: 2400),
        (width: 1320, height: 2868),
        (width: 2064, height: 2752),
        (width: 2400, height: 1080),
        (width: 1000, height: 1000),
        (width: 1080, height: 9000),
      ]) {
        for (final top in [page.width * 0.08, page.height * 0.4]) {
          final box = placeDevice(page, capture, top: top);
          final reason = '$capture on ${size.name} below $top: $box';
          expect(
            box.left,
            greaterThanOrEqualTo(page.width * 0.0799),
            reason: reason,
          );
          expect(
            box.left * 2 + box.width,
            closeTo(page.width, 0.01),
            reason: reason,
          );
          expect(box.top, greaterThanOrEqualTo(top), reason: reason);
          final screen = box.height - 10 * box.unit;
          final shown = page.height - box.top - 5 * box.unit;
          expect(shown / screen, greaterThanOrEqualTo(0.799), reason: reason);
        }
      }
    }
    // The design draws the phone 84% as wide as the text area.
    final phone = placeDevice(ScreenshotSize.playPhone.pixels, (
      width: 1080,
      height: 2400,
    ), top: 616);
    expect(phone.width / (1080 * 0.84), closeTo(0.84, 0.01));
  });
}
