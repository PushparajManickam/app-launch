import 'package:app_launch/core/router/app_router.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  const appRoutes = [
    Routes.overview,
    Routes.logo,
    Routes.screenshots,
    Routes.validator,
    Routes.release,
    Routes.checklist,
  ];

  for (final width in [360.0, 390.0, 700.0, 768.0, 1024.0, 1440.0]) {
    testWidgets('every page fits at $width px', (tester) async {
      for (final route in [
        Routes.landing,
        Routes.setup,
        Routes.projects,
        ...appRoutes,
        '/no-such-page',
      ]) {
        await openApp(tester, route, saved: sample, width: width);
        expect(tester.takeException(), isNull, reason: route);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('controls are at least 44 px in a desktop browser', (
    tester,
  ) async {
    for (final width in [390.0, 1440.0]) {
      for (final route in [
        Routes.landing,
        Routes.setup,
        Routes.projects,
        ...appRoutes,
      ]) {
        await openApp(tester, route, saved: sample, width: width);
        // Tall enough to show, and so check, the whole page.
        tester.view.physicalSize = Size(width, 5000);
        await tester.pumpAndSettle();
        await expectLater(
          tester,
          meetsGuideline(const _ControlSize()),
          reason: '$route at $width',
        );
        // The guideline only knows controls that can be tapped.
        for (final slider in find.byType(Slider).evaluate()) {
          expect(slider.size!.height, greaterThanOrEqualTo(44));
        }
        await tester.pumpWidget(const SizedBox());
      }
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('/app pages open setup when there is no project', (tester) async {
    for (final route in appRoutes) {
      await openApp(tester, route);
      expect(
        find.text('What is your app called?'),
        findsOneWidget,
        reason: route,
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('not-found page leads back home', (tester) async {
    await openApp(tester, '/no-such-page');
    expect(find.text('Page not found'), findsOneWidget);
    await tapText(tester, 'Go to the home page');
    expect(find.textContaining('Your app works'), findsOneWidget);
  });

  testWidgets('the studios show their status beside the export button', (
    tester,
  ) async {
    for (final (route, action) in [
      (Routes.logo, 'Export icon set'),
      (Routes.screenshots, 'Export screenshots'),
    ]) {
      await openApp(tester, route, saved: sample);
      final status = find.text('Not exported yet');
      final button = find.widgetWithText(FilledButton, action);
      expect(
        tester.getCenter(status).dy,
        moreOrLessEquals(tester.getCenter(button).dy, epsilon: 1),
      );
      expect(
        tester.getTopLeft(button).dx - tester.getTopRight(status).dx,
        moreOrLessEquals(18, epsilon: 1),
      );
      await tester.pumpWidget(const SizedBox());

      await openApp(tester, route, saved: sample, width: 390);
      expect(
        tester.getBottomLeft(status).dy,
        lessThan(tester.getTopLeft(button).dy),
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('landing menu scrolls to its section', (tester) async {
    await openApp(tester, Routes.landing);
    final table = find.text('What each store asks for');
    expect(tester.getTopLeft(table).dy, greaterThan(900));
    await tapText(tester, 'Store specs');
    expect(tester.getTopLeft(table).dy, inInclusiveRange(0, 900));
  });
}

/// Read-only text can be selected, but it is not a control.
class _ControlSize extends MinimumTapTargetGuideline {
  const _ControlSize() : super(size: const Size(44, 44), link: 'the design');

  @override
  bool shouldSkipNode(SemanticsNode node) =>
      super.shouldSkipNode(node) || node.flagsCollection.isReadOnly;
}
