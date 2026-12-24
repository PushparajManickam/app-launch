import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/branding/icon_painter.dart';

class AppLaunchApp extends ConsumerWidget {
  const AppLaunchApp({super.key, this.webFonts = true});

  /// Tests turn this off so they never touch the network.
  final bool webFonts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final light = buildTheme(Brightness.light, webFonts: webFonts);
    letterFontFamily = light.textTheme.headlineLarge?.fontFamily;
    return MaterialApp.router(
      title: 'AppLaunch',
      debugShowCheckedModeBanner: false,
      theme: light,
      darkTheme: buildTheme(Brightness.dark, webFonts: webFonts),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
