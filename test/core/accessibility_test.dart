import 'dart:ui' show Tristate;

import 'package:app_launch/core/router/app_router.dart';
import 'package:app_launch/core/theme/app_theme.dart';
import 'package:app_launch/core/widgets/heading.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

const _menu = [
  'Skip to content',
  'AppLaunch',
  'Overview',
  'Logo studio',
  'Screenshots',
  'Validator',
  'Release',
  'Checklist',
  'All projects',
];

/// Every page, with its name in the browser tab.
const _pages = {
  Routes.landing: 'AppLaunch',
  Routes.setup: 'Set up your app | AppLaunch',
  Routes.projects: 'Your projects | AppLaunch',
  Routes.overview: 'Overview | AppLaunch',
  Routes.logo: 'Logo studio | AppLaunch',
  Routes.screenshots: 'Screenshot studio | AppLaunch',
  Routes.validator: 'Validator | AppLaunch',
  Routes.release: 'Release guide | AppLaunch',
  Routes.checklist: 'Publishing checklist | AppLaunch',
  '/no-such-page': 'Page not found | AppLaunch',
};

void main() {
  for (final MapEntry(key: route, value: name) in _pages.entries) {
    for (final width in [360.0, 1440.0]) {
      testWidgets('$route fits text at 200% at $width px', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await openApp(tester, route, saved: sample, width: width);
        // Tall enough to lay out the whole page.
        tester.view.physicalSize = Size(width, 9000);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        // No text keeps its size or shrinks to fit. An icon or picture may.
        final small = [
          for (final text in tester.renderObjectList<RenderParagraph>(
            find.byElementPredicate(
              (element) => element.renderObject is RenderParagraph,
            ),
          ))
            if (text.text.style?.fontFamily != 'MaterialIcons' &&
                !_inPicture(text) &&
                (text.textScaler.scale(10) != 20 ||
                    text.getTransformTo(null).entry(1, 1) < 1))
              text.text.toPlainText(),
        ];
        expect(small.toSet(), isEmpty);
      });
    }

    testWidgets('$route has a tab title, and a name for each control', (
      tester,
    ) async {
      final titles = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemChrome.setApplicationSwitcherDescription') {
            titles.add(
              (call.arguments as Map<Object?, Object?>)['label']! as String,
            );
          }
          return null;
        },
      );
      await openApp(tester, route, saved: sample);
      expect(titles.last, name);

      final nameless = _nodes(tester).where(
        (node) =>
            (node.flagsCollection.isButton ||
                node.flagsCollection.isTextField ||
                node.flagsCollection.isSlider ||
                node.getSemanticsData().hasAction(SemanticsAction.tap)) &&
            _label(node).isEmpty,
      );
      expect(nameless, isEmpty);
    });
  }

  testWidgets('screen readers can jump to the parts of a page', (tester) async {
    for (final (route, groups) in [
      (Routes.landing, <String>[]),
      (Routes.setup, ['Your project so far']),
      ('/no-such-page', <String>[]),
      (Routes.overview, ['Project', 'Store', 'Checks by stage']),
      (Routes.logo, ['Project', 'Background', 'Launcher crop']),
      (
        Routes.screenshots,
        ['Project', 'Screenshot size', 'Background', 'Text color'],
      ),
      (Routes.validator, ['Project', 'Check an image', 'Filter results']),
      (Routes.release, ['Project', 'Platform']),
      (Routes.checklist, ['Project', 'Store']),
    ]) {
      await openApp(tester, route, saved: sample);
      List<String> named(SemanticsRole role) => [
        for (final node in _nodes(tester))
          if (node.role == role) node.label,
      ];
      expect(named(SemanticsRole.main), [''], reason: route);
      expect(
        named(SemanticsRole.navigation),
        route.startsWith('/app/') ? ['Main'] : isEmpty,
        reason: route,
      );
      expect(_nodes(tester).map((node) => node.label), containsAll(groups));
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('Tab goes through the menu, then through the page', (
    tester,
  ) async {
    for (final (route, order) in [
      (
        Routes.overview,
        [
          'Google Play',
          'App Store',
          'Brand',
          'Set the version',
          'Edit project',
          'Delete project',
        ],
      ),
      (
        Routes.logo,
        [
          'Export icon set',
          'Upload a PNG',
          'Violet',
          'Lilac',
          'Symbol size',
          'Circle',
          'iOS',
          'Show keylines',
        ],
      ),
      (
        Routes.screenshots,
        [
          'Google Play phone',
          'iPad 13 inch',
          'Edit screenshot 1',
          'Edit screenshot 3',
          'Upload captures',
          'Add screenshot',
          'Remove screenshot',
          'Title for screenshot 1',
          'Caption for screenshot 1',
          'Violet',
          'Lilac',
          'Above',
          'Left',
          'Device size',
        ],
      ),
      (
        Routes.validator,
        ['Check an image as', 'Choose image', 'All 13', 'App Store'],
      ),
      (
        Routes.release,
        [
          'Android',
          'iOS',
          'Set the version',
          'Upload to a testing track',
          'pubspec.yaml',
          'Mark as done',
        ],
      ),
      (
        Routes.checklist,
        [
          'Google Play',
          'App name',
          'Short description',
          'Content rating',
          'Privacy policy link',
          'See overall readiness',
        ],
      ),
    ]) {
      await openApp(tester, route, saved: sample);
      final stops = <String>[];
      while (stops.length < 60) {
        await _press(tester, LogicalKeyboardKey.tab);
        final label = _focused(tester);
        if (stops.isNotEmpty && label == stops.first) break;
        stops.add(label);
      }
      expect(stops.take(_menu.length), _menu, reason: route);
      _expectInOrder(stops.skip(_menu.length), order, route);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a screen reader finishes a column before the next one', (
    tester,
  ) async {
    for (final (route, order) in [
      (
        Routes.setup,
        ['What is your app called?', 'App name', 'Package ID', 'Continue'],
      ),
      (
        Routes.overview,
        [
          'Do these next',
          'more are waiting after these',
          'Listing preview',
          'No screenshots yet',
          'Edit project',
        ],
      ),
      (
        Routes.logo,
        [
          'Logo studio',
          'Export icon set',
          'Icon preview',
          'Upload a PNG',
          'Files in the set',
        ],
      ),
      (
        Routes.screenshots,
        [
          'Capture for screenshot 1',
          'Remove screenshot',
          'Caption for screenshot 1',
          'Background',
          'Violet',
        ],
      ),
      (
        Routes.release,
        [
          'Set the version',
          'Upload to a testing track',
          'Watch out: ',
          'Mark as done',
        ],
      ),
      (
        Routes.checklist,
        ['App name', 'Privacy policy link', 'Next: ', 'See overall readiness'],
      ),
    ]) {
      await openApp(tester, route, saved: sample);
      final labels = tester.semantics.simulatedAccessibilityTraversal().map(
        _label,
      );
      final page = labels.toList();
      final content = page.indexWhere((label) => label == 'All projects') + 1;
      _expectInOrder(page.skip(content), order, route);
      await tester.pumpWidget(const SizedBox());
    }
  });

  for (final route in _pages.keys) {
    testWidgets('the page keys scroll $route', (tester) async {
      await openApp(tester, route, saved: sample);
      tester.view.physicalSize = const Size(1440, 400);
      await tester.pumpAndSettle();
      final title = find.byWidgetPredicate(
        (widget) => widget is Heading && widget.level == 1,
      );
      final before = tester.getTopLeft(title).dy;
      await _press(tester, LogicalKeyboardKey.pageDown);
      final after = tester.getTopLeft(title).dy;
      expect(after, lessThan(before));
      // Also while the focus is in the menu.
      await _press(tester, LogicalKeyboardKey.tab);
      await _press(tester, LogicalKeyboardKey.tab);
      await _press(tester, LogicalKeyboardKey.pageUp);
      expect(tester.getTopLeft(title).dy, greaterThan(after));
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
  }

  testWidgets('a page that a key opens starts at its heading', (tester) async {
    await openApp(tester, Routes.overview, saved: sample);
    await _tabTo(tester, 'Release');
    await _press(tester, LogicalKeyboardKey.enter);
    expect(_focused(tester), 'Build and sign the release');
    await _press(tester, LogicalKeyboardKey.tab);
    expect(_focused(tester), 'Android');
  });

  testWidgets('a link to a part of the page takes the focus along', (
    tester,
  ) async {
    await openApp(tester, Routes.landing);
    await _tabTo(tester, 'Tools');
    await _press(tester, LogicalKeyboardKey.enter);
    expect(_focused(tester), 'Logo studio');
    await _press(tester, LogicalKeyboardKey.tab);
    expect(_focused(tester), 'Open logo studio');
  });

  testWidgets('a step opened on a phone takes the focus along', (tester) async {
    await openApp(tester, Routes.release, saved: sample, width: 390);
    await _tabTo(tester, 'Build the app bundle');
    await _press(tester, LogicalKeyboardKey.enter);
    expect(_focused(tester), 'Build the app bundle');
    await _press(tester, LogicalKeyboardKey.tab);
    expect(_focused(tester), 'Terminal');
  });

  testWidgets('an open list shows which entry has the focus', (tester) async {
    await openApp(tester, Routes.validator, saved: sample);
    await _tabTo(tester, 'Check an image as');
    await _press(tester, LogicalKeyboardKey.enter);
    final ring = const AppTokens().controlShape(radius: 8).resolve({
      WidgetState.focused,
    });
    Finder ringed(String entry) => find.ancestor(
      of: find.text(entry),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration == ShapeDecoration(shape: ring),
      ),
    );
    expect(ringed('Google Play icon, 512 × 512'), findsOneWidget);
    expect(ringed('App Store icon, 1024 × 1024'), findsNothing);
    await _press(tester, LogicalKeyboardKey.arrowDown);
    expect(ringed('Google Play icon, 512 × 512'), findsNothing);
    expect(ringed('App Store icon, 1024 × 1024'), findsOneWidget);
  });

  for (final still in [true, false]) {
    testWidgets('links ${still ? 'jump' : 'scroll'} when the system asks for '
        '${still ? 'less' : 'normal'} motion', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: still);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      for (final (route, width, link, target) in [
        (Routes.landing, 1440.0, 'Store specs', 'What each store asks for'),
        (Routes.release, 390.0, 'Set the version', 'Set the version'),
      ]) {
        await openApp(tester, route, saved: sample, width: width);
        final heading = find.widgetWithText(Heading, target);
        await tester.ensureVisible(find.text(link).first);
        await tester.pump();
        await tester.tap(find.text(link).first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        final soon = tester.getTopLeft(heading).dy;
        await tester.pumpAndSettle();
        final end = tester.getTopLeft(heading).dy;
        expect(soon == end, still, reason: '$route: $soon, then $end');
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('a page that a click opens has no focus yet', (tester) async {
    await openApp(tester, Routes.overview, saved: sample);
    await tapText(tester, 'Release');
    expect(find.text('Build and sign the release'), findsOneWidget);
    expect(_focused(tester), isEmpty);
  });

  testWidgets('a step that a key opens starts at its heading', (tester) async {
    await openApp(tester, Routes.setup, saved: sample);
    await _tabTo(tester, 'Continue');
    await _press(tester, LogicalKeyboardKey.enter);
    expect(_focused(tester), 'Where will you publish?');
    await _press(tester, LogicalKeyboardKey.tab);
    expect(_focused(tester), 'Google Play');
  });

  testWidgets('the arrow keys scroll the limits in a narrow window', (
    tester,
  ) async {
    await openApp(tester, Routes.landing, width: 390);
    await _tabTo(tester, 'Store limits');
    final column = find.text('App Store').hitTestable();
    expect(column, findsNothing);
    // What the right arrow key does in a browser.
    for (var i = 0; i < 6; i++) {
      Actions.invoke(
        primaryFocus!.context!,
        const ScrollIntent(direction: AxisDirection.right),
      );
      await tester.pumpAndSettle();
    }
    expect(column, findsOneWidget);
  });

  testWidgets('the skip link jumps over the menu', (tester) async {
    await openApp(tester, Routes.release, saved: sample);
    final link = find.text('Skip to content');
    expect(link.hitTestable(), findsNothing);
    await _press(tester, LogicalKeyboardKey.tab);
    expect(link.hitTestable(), findsOneWidget);
    await _press(tester, LogicalKeyboardKey.enter);
    expect(link.hitTestable(), findsNothing);
    expect(_focused(tester), 'Build and sign the release');
    await _press(tester, LogicalKeyboardKey.tab);
    expect(_focused(tester), 'Android');
  });
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

/// Presses Tab until the focus is on the control named [start].
Future<void> _tabTo(WidgetTester tester, String start) async {
  for (var i = 0; i < 60; i++) {
    await _press(tester, LogicalKeyboardKey.tab);
    if (_focused(tester).startsWith(start)) return;
  }
  fail('Tab never reached $start');
}

Iterable<SemanticsNode> _nodes(WidgetTester tester) sync* {
  final queue = [
    tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!,
  ];
  while (queue.isNotEmpty) {
    final node = queue.removeLast();
    if (!node.isMergedIntoParent) yield node;
    node.visitChildren((child) {
      queue.add(child);
      return true;
    });
  }
}

/// Whether [object] is artwork: screen readers get one name for all of it.
bool _inPicture(RenderObject object) {
  for (var up = object.parent; up != null; up = up.parent) {
    if (up is RenderSemanticsAnnotations && (up.properties.image ?? false)) {
      return true;
    }
  }
  return false;
}

/// What a screen reader says, with the text merged from inside the control.
String _label(SemanticsNode node) => node.getSemanticsData().label.trim();

/// The first line of what a screen reader says for the focused control.
String _focused(WidgetTester tester) => _nodes(tester)
    .where(
      (node) =>
          node.getSemanticsData().flagsCollection.isFocused == Tristate.isTrue,
    )
    .map((node) => _label(node).split('\n').first)
    .join(' and ');

/// [labels] has all of [starts], in the same order, with others in between.
void _expectInOrder(
  Iterable<String> labels,
  List<String> starts,
  String where,
) {
  final found = [
    for (final label in labels)
      for (final start in starts)
        if (label.startsWith(start) ||
            (start.startsWith('more') && label.contains(start)))
          start,
  ];
  final once = <String>[];
  for (final start in found) {
    if (!once.contains(start)) once.add(start);
  }
  expect(once, starts, reason: '$where: ${labels.join(' > ')}');
}
