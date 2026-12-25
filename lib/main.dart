import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

void main() {
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  // Flutter Web hides content from screen readers until this is on.
  SemanticsBinding.instance.ensureSemantics();
  LicenseRegistry.addLicense(() async* {
    const fonts = {
      'Gabarito': 'Gabarito',
      'Albert Sans': 'AlbertSans',
      'Fira Code': 'FiraCode',
    };
    for (final MapEntry(key: name, value: file) in fonts.entries) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString('assets/fonts/$file-OFL.txt'));
    }
  });
  runApp(const AppLaunch());
}
