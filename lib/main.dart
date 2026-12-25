import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'features/project/data/project_store.dart';
import 'features/project/presentation/project_cubit.dart';

Future<void> main() async {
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
  final store = ProjectStore(await SharedPreferences.getInstance());
  runApp(AppLaunch(project: await ProjectCubit.restore(store)));
}
