import 'package:app_launch/core/router/app_router.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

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
        ...appRoutes,
        '/no-such-page',
      ]) {
        await openApp(tester, route, saved: sample, width: width);
        expect(tester.takeException(), isNull, reason: route);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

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

  testWidgets('landing menu scrolls to its section', (tester) async {
    await openApp(tester, Routes.landing);
    final table = find.text('What each store asks for');
    expect(tester.getTopLeft(table).dy, greaterThan(900));
    await tapText(tester, 'Store specs');
    expect(tester.getTopLeft(table).dy, inInclusiveRange(0, 900));
  });
}
