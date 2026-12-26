import 'dart:typed_data';

import 'package:app_launch/core/browser/browser.dart';
import 'package:app_launch/core/router/app_router.dart';
import 'package:app_launch/features/project/domain/backdrop.dart';
import 'package:app_launch/features/project/domain/logo.dart';
import 'package:app_launch/features/project/domain/project.dart';
import 'package:app_launch/features/project/domain/screenshots.dart';
import 'package:app_launch/features/project/presentation/project_cubit.dart';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

const play = ScreenshotSize.playPhone, iphone = ScreenshotSize.iphone;

List<PickedFile> captures(int count) => [
  for (var i = 1; i <= count; i++) (name: 'shot$i.png', bytes: png(54, 120)),
];

Finder shot(int number) => find.bySemanticsLabel(
  RegExp('^Edit screenshot $number:'),
  skipOffstage: false,
);

Future<void> tapShot(WidgetTester tester, int number) async {
  await scrollTo(tester, shot(number));
  await tester.tap(shot(number));
  await tester.pumpAndSettle();
}

FilledButton button(WidgetTester tester, String label) =>
    tester.widget(find.widgetWithText(FilledButton, label));

/// [count] screenshots with stored captures.
(Project, FakeBrowser) withCaptures(int count, {ScreenshotSize size = play}) {
  final keys = [for (var i = 0; i < count; i++) 'key$i'];
  return (
    sample.copyWith(
      screenshots: const ScreenshotSet().withCaptures(size, keys, at: 0),
    ),
    FakeBrowser()..images.addAll({for (final key in keys) key: png(54, 120)}),
  );
}

void main() {
  ScreenshotSet set(ProjectCubit project) => project.state!.screenshots;

  for (final width in [390.0, 1440.0]) {
    testWidgets('captures become exported files at $width px', (tester) async {
      final browser = FakeBrowser()..files = captures(3);
      final project = await openApp(
        tester,
        Routes.screenshots,
        saved: sample,
        browser: browser,
        width: width,
      );
      expect(find.text('Not exported yet'), findsOneWidget);
      expect(button(tester, 'Export screenshots').onPressed, isNull);

      await tapAndWait(
        tester,
        'Upload captures',
        () => set(project).readyAt(play).length == 3,
      );
      expect(browser.images, hasLength(3));

      await tester.enterText(
        find.byType(TextField).last,
        'Draw a new kolam ' * 4,
      );
      await tester.pumpAndSettle();
      expect(find.text('45 of 45'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Draw a new\nkolam');
      await tester.pumpAndSettle();
      expect(set(project).shots.first.caption, 'Draw a newkolam');

      await tapShot(tester, 2);
      expect(find.text('Caption for screenshot 2'), findsOneWidget);
      expect(find.text('0 of 45'), findsOneWidget);
      await scrollTo(tester, find.bySemanticsLabel('White'));
      await tester.tap(find.bySemanticsLabel('White'));
      await tester.pumpAndSettle();
      expect(set(project).shots.map((s) => s.background), [
        Backdrop.violet,
        Backdrop.white,
        Backdrop.night,
      ]);

      await tapAndWait(
        tester,
        'Export 3 screenshots',
        () => set(project).exportedAt(play) == 3,
      );
      expect(find.text('Exported 3 files at 1080 × 1920 px'), findsOneWidget);
      final zip = ZipDecoder().decodeBytes(
        browser.downloads['kolamdaily-screenshots-1080x1920.zip']!,
      );
      for (final file in zip.files) {
        final image = img.decodePng(file.readBytes()!)!;
        expect((image.width, image.height), (1080, 1920), reason: file.name);
      }
      expect(zip.files, hasLength(3));

      await tester.enterText(find.byType(TextField).last, 'New');
      await tester.pumpAndSettle();
      expect(find.text('Not exported yet'), findsOneWidget);
    });
  }

  testWidgets('each size keeps its own captures', (tester) async {
    final (saved, browser) = withCaptures(2);
    await openApp(
      tester,
      '${Routes.screenshots}?size=iphone',
      saved: saved,
      browser: browser,
    );
    expect(find.text('Export screenshots'), findsOneWidget);
    expect(find.textContaining('Apple can reject'), findsOneWidget);
    await tapText(tester, 'Google Play phone');
    expect(find.text('Export 2 screenshots'), findsOneWidget);
  });

  testWidgets('only the sizes of the chosen stores show', (tester) async {
    await openApp(
      tester,
      '${Routes.screenshots}?size=ipad',
      saved: sample.copyWith(stores: {Store.googlePlay}),
    );
    expect(find.text('Google Play phone'), findsOneWidget);
    expect(find.text('iPhone 6.9 inch'), findsNothing);
    expect(find.text('iPad 13 inch'), findsNothing);
  });

  testWidgets('an app for iPhone only needs no iPad screenshots', (
    tester,
  ) async {
    final project = await openApp(tester, Routes.screenshots, saved: sample);
    expect(find.text('My app is for iPhone only'), findsNothing);
    await tapText(tester, 'iPad 13 inch');
    await tapText(tester, 'My app is for iPhone only');
    expect(set(project).iphoneOnly, isTrue);
    await tapText(tester, 'Validator');
    expect(find.text('Not needed'), findsOneWidget);
  });

  testWidgets('a new capture replaces the stored one', (tester) async {
    final (saved, browser) = withCaptures(2);
    browser.file = (name: 'new.png', bytes: png(60, 120));
    final project = await openApp(
      tester,
      Routes.screenshots,
      saved: saved,
      browser: browser,
    );
    await tapShot(tester, 2);
    await tapAndWait(
      tester,
      'Replace capture',
      () => !browser.images.containsKey('key1'),
    );
    expect(browser.images, hasLength(2));
    final used = set(project).shots.map((s) => s.captures[play]).nonNulls;
    expect(browser.images.keys, containsAll(used));
  });

  testWidgets('screenshots are added and removed, with a question first', (
    tester,
  ) async {
    final (saved, browser) = withCaptures(3);
    final project = await openApp(
      tester,
      Routes.screenshots,
      saved: saved,
      browser: browser,
    );
    await tapText(tester, 'Add screenshot');
    expect(find.text('Caption for screenshot 4'), findsOneWidget);
    // Nothing is lost with an empty one.
    await tapText(tester, 'Remove screenshot');
    expect(set(project).shots, hasLength(3));
    expect(find.text('Caption for screenshot 3'), findsOneWidget);

    await tapText(tester, 'Remove screenshot');
    await tapText(tester, 'Keep screenshot');
    expect(set(project).shots, hasLength(3));
    for (var left = 2; left > 0; left--) {
      await tapText(tester, 'Remove screenshot');
      await tester.tap(find.widgetWithText(FilledButton, 'Remove screenshot'));
      await tester.pumpAndSettle();
      expect(set(project).shots, hasLength(left));
      expect(browser.images, hasLength(left));
    }
    expect(find.text('Remove screenshot', skipOffstage: false), findsNothing);
  });

  testWidgets('no more captures than the store takes', (tester) async {
    final (saved, browser) = withCaptures(6);
    browser.files = captures(4);
    final project = await openApp(
      tester,
      Routes.screenshots,
      saved: saved,
      browser: browser,
    );
    await tapText(tester, 'Add screenshot');
    await tapAndWait(
      tester,
      'Upload captures',
      () => set(project).readyAt(play).length == 8,
    );
    expect(set(project).shots, hasLength(8));
    expect(browser.images, hasLength(8));
    expect(find.textContaining('so 2 files were left out'), findsOneWidget);
    expect(find.text('Add screenshot', skipOffstage: false), findsNothing);
  });

  testWidgets('a file that is no image is named and left out', (tester) async {
    final browser = FakeBrowser()
      ..files = [(name: 'notes.txt', bytes: Uint8List(9)), ...captures(1)];
    final project = await openApp(
      tester,
      Routes.screenshots,
      saved: sample,
      browser: browser,
    );
    await tapAndWait(
      tester,
      'Upload captures',
      () => set(project).readyAt(play).length == 1,
    );
    expect(find.textContaining('notes.txt could not be read'), findsOneWidget);
  });

  testWidgets('a lost capture is reported and stops the export', (
    tester,
  ) async {
    final (saved, browser) = withCaptures(2);
    browser.images.remove('key1');
    await openApp(tester, Routes.screenshots, saved: saved, browser: browser);
    expect(
      find.textContaining('no longer in this browser', skipOffstage: false),
      findsNothing,
    );
    await tapAndWait(
      tester,
      'Export 2 screenshots',
      () => find
          .textContaining('capture of screenshot 2 is no longer')
          .evaluate()
          .isNotEmpty,
    );
    expect(browser.downloads, isEmpty);
    await tapShot(tester, 2);
    expect(find.textContaining('no longer in this browser'), findsOneWidget);
    expect(find.text('Replace capture'), findsOneWidget);
  });

  testWidgets('a browser that stores no pictures says so', (tester) async {
    final browser = FakeBrowser()
      ..broken = true
      ..files = captures(1);
    final project = await openApp(
      tester,
      Routes.screenshots,
      saved: sample,
      browser: browser,
    );
    await tapAndWait(
      tester,
      'Upload captures',
      () => find.textContaining('could not be saved').evaluate().isNotEmpty,
    );
    expect(set(project).readyAt(play), isEmpty);
  });

  testWidgets('an export goes on when another screen opens', (tester) async {
    final (saved, browser) = withCaptures(2);
    final project = await openApp(
      tester,
      Routes.screenshots,
      saved: saved,
      browser: browser,
    );
    await tester.runAsync(() async {
      await tester.tap(find.text('Export 2 screenshots'));
      await tester.pump();
      await tester.tap(find.text('Checklist'));
      for (var i = 0; i < 200 && set(project).exportedAt(play) == 0; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
        await tester.pump();
      }
    });
    expect(browser.downloads, hasLength(1));
    expect(set(project).exportedAt(play), 2);
  });

  testWidgets('an export that fails says so on another screen', (tester) async {
    final (saved, browser) = withCaptures(2);
    browser.images.remove('key1');
    await openApp(tester, Routes.screenshots, saved: saved, browser: browser);
    final problem = find.textContaining('capture of screenshot 2 is no longer');
    await tester.runAsync(() async {
      await tester.tap(find.text('Export 2 screenshots'));
      await tester.pump();
      await tester.tap(find.text('Checklist'));
      for (var i = 0; i < 80 && problem.evaluate().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
        await tester.pump();
      }
    });
    await tester.pumpAndSettle();
    expect(find.text('Publishing checklist'), findsOneWidget);
    expect(problem, findsOneWidget);
    expect(browser.downloads, isEmpty);
  });

  testWidgets('a full browser still gives the ZIP, and says what failed', (
    tester,
  ) async {
    final (saved, browser) = withCaptures(1);
    await openApp(tester, Routes.screenshots, saved: saved, browser: browser);
    browser.full = true;
    await tapAndWait(
      tester,
      'Export 1 screenshot',
      () => find.textContaining('could not be').evaluate().isNotEmpty,
    );
    expect(browser.downloads, hasLength(1));
    expect(find.textContaining('project could not be saved'), findsOneWidget);
    expect(find.text('Not exported yet'), findsOneWidget);
  });

  testWidgets('the logo studio leaves the captures alone', (tester) async {
    final (saved, browser) = withCaptures(2);
    browser.images['symbol'] = png(80, 80);
    await openApp(
      tester,
      Routes.logo,
      saved: saved.copyWith(logo: const Logo(hasSymbol: true)),
      browser: browser,
    );
    await tapText(tester, 'Use initials');
    expect(browser.images.keys, ['key0', 'key1']);
  });

  testWidgets('the dashboard shows the set and opens the right size', (
    tester,
  ) async {
    final (saved, browser) = withCaptures(1, size: iphone);
    final project = await openApp(
      tester,
      Routes.overview,
      saved: saved.copyWith(
        done: {
          for (final id in ['version', 'bundleId', 'permissions', 'signing'])
            'ios.$id',
          for (final id in ['archive', 'record', 'testflight']) 'ios.$id',
        },
      ),
      browser: browser,
    );
    expect(find.text('No screenshots yet'), findsOneWidget);
    await tapText(tester, 'App Store');
    expect(find.text('1 screenshot, not exported yet'), findsOneWidget);
    await tester.tap(find.text('Create set').first);
    await tester.pumpAndSettle();
    expect(find.text('Export 1 screenshot'), findsOneWidget);

    await tapText(tester, 'Overview');
    await tapText(tester, 'Delete project');
    await tester.tap(find.text('Delete project').last);
    await tester.pumpAndSettle();
    expect(project.state, isNull);
    expect(browser.images, isEmpty);
  });
}
