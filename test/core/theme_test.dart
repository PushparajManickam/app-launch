import 'package:app_launch/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';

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
      (t.violetDark, t.lavender),
      (t.muted, t.lavender),
      (t.muted, t.lavenderPale),
      (t.violet, t.lavenderTint),
      (t.line, t.ink),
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
}
