import 'package:app_launch/app.dart';
import 'package:app_launch/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('text colours keep at least 4.5:1 contrast', () {
    const t = AppTokens();
    for (final (text, background) in [
      (t.ink, t.surface),
      (t.ink, t.lavender),
      (t.ink, t.lavenderStrong),
      (t.inkSoft, t.lavender),
      (t.muted, t.surface),
      (t.muted, t.lavenderPale),
      (t.violet, t.surface),
      (t.violet, t.lavenderPale),
      (t.violetDark, t.lavenderTint),
      (t.violetDark, t.navActive),
      (t.surface, t.violet),
      (t.surface, t.violetDark),
      (t.surface, t.lilacDeep),
      (t.surface, t.ink),
      (t.line, t.ink),
      (t.warnText, t.warnBg),
      (t.warnText, t.surface),
    ]) {
      final a = text.computeLuminance(), b = background.computeLuminance();
      final ratio = a > b ? (a + .05) / (b + .05) : (b + .05) / (a + .05);
      expect(ratio, greaterThanOrEqualTo(4.5), reason: '$text on $background');
    }
  });

  for (final width in [360.0, 390.0, 1440.0]) {
    for (final (route, headline) in [
      ('/', 'Your app works. Now get it in the stores.'),
      ('/no-such-page', 'Page not found'),
    ]) {
      testWidgets('$route fits at $width px', (tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = Size(width, 844);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(AppLaunch(initialLocation: route));
        await tester.pumpAndSettle();
        expect(find.text(headline), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('not-found page leads back home', (tester) async {
    await tester.pumpWidget(const AppLaunch(initialLocation: '/no-such-page'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Go to the home page'));
    await tester.tap(find.text('Go to the home page'));
    await tester.pumpAndSettle();
    expect(find.text('Page not found'), findsNothing);
    expect(find.textContaining('Your app works'), findsOneWidget);
  });
}
