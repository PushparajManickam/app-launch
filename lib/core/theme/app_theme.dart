import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../services/project_repository.dart';

abstract final class Palette {
  static const pine = Color(0xFF0F4F47);
  static const pineDeep = Color(0xFF0C2420);
  static const marigold = Color(0xFFFFB81C);
  static const onMarigold = Color(0xFF241900);
  static const mist = Color(0xFFEFF4F2);
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _key = 'themeMode';

  @override
  ThemeMode build() =>
      ThemeMode.values.asNameMap()[ref
          .watch(preferencesProvider)
          .getString(_key)] ??
      ThemeMode.system;

  void set(ThemeMode mode) {
    state = mode;
    ref.read(preferencesProvider).setString(_key, mode.name).ignore();
  }
}

/// Light and dark themes. Tests pass `webFonts: false` to stay offline.
ThemeData buildTheme(Brightness brightness, {bool webFonts = true}) {
  final light = brightness == Brightness.light;
  final ink = light ? const Color(0xFF12302B) : const Color(0xFFE8F1EE);
  final muted = light ? const Color(0xFF4B635E) : const Color(0xFFA9C0BA);
  final line = light ? const Color(0xFFCBD8D4) : const Color(0xFF2F5850);
  final surface = light ? Colors.white : const Color(0xFF133630);
  final ground = light ? Palette.mist : Palette.pineDeep;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: light ? Palette.pine : Palette.marigold,
    onPrimary: light ? Colors.white : Palette.onMarigold,
    primaryContainer: light ? const Color(0xFFD5E8E2) : const Color(0xFF1F4D44),
    onPrimaryContainer: ink,
    secondary: Palette.marigold,
    onSecondary: Palette.onMarigold,
    secondaryContainer: light
        ? const Color(0xFFFFEBC2)
        : const Color(0xFF4A3A10),
    onSecondaryContainer: light ? Palette.onMarigold : const Color(0xFFFFE6B0),
    error: light ? const Color(0xFFB3372A) : const Color(0xFFFF9C8A),
    onError: light ? Colors.white : const Color(0xFF3B0A04),
    errorContainer: light ? const Color(0xFFFBE0DB) : const Color(0xFF55231B),
    onErrorContainer: light ? const Color(0xFF5E170E) : const Color(0xFFFFDAD3),
    surface: surface,
    onSurface: ink,
    onSurfaceVariant: muted,
    surfaceContainerLowest: surface,
    surfaceContainerLow: surface,
    surfaceContainer: surface,
    surfaceContainerHigh: surface,
    surfaceContainerHighest: light
        ? const Color(0xFFE3ECE9)
        : const Color(0xFF1B443C),
    outline: light ? const Color(0xFF6E8882) : const Color(0xFF7D9A93),
    outlineVariant: line,
  );

  final display = webFonts
      ? GoogleFonts.bricolageGrotesque()
      : const TextStyle();
  final body = webFonts ? GoogleFonts.hankenGrotesk() : const TextStyle();
  TextStyle d(double size, [double height = 1.12]) => display.copyWith(
    fontSize: size,
    height: height,
    fontWeight: FontWeight.w700,
    letterSpacing: -size * 0.018,
    color: ink,
  );
  TextStyle b(double size, FontWeight weight, [Color? color]) => body.copyWith(
    fontSize: size,
    height: 1.5,
    letterSpacing: 0,
    fontWeight: weight,
    color: color ?? ink,
  );

  final text = TextTheme(
    displayLarge: d(64, 1.02),
    displayMedium: d(48, 1.05),
    displaySmall: d(38),
    headlineLarge: d(32),
    headlineMedium: d(26),
    headlineSmall: d(21, 1.2),
    titleLarge: d(19, 1.25),
    titleMedium: b(16, FontWeight.w600),
    titleSmall: b(14, FontWeight.w600),
    bodyLarge: b(17, FontWeight.w400),
    bodyMedium: b(15, FontWeight.w400),
    bodySmall: b(13, FontWeight.w400, muted),
    labelLarge: b(15, FontWeight.w600),
    labelMedium: b(13, FontWeight.w500),
    labelSmall: b(12, FontWeight.w500, muted),
  );

  const buttonShape = StadiumBorder();
  const buttonPadding = EdgeInsets.symmetric(horizontal: 22, vertical: 16);
  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(6),
    borderSide: BorderSide(color: scheme.outline),
  );

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: ground,
    textTheme: text,
    dividerTheme: DividerThemeData(color: line, space: 1, thickness: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: buttonShape,
        padding: buttonPadding,
        textStyle: text.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: buttonShape,
        padding: buttonPadding,
        foregroundColor: ink,
        side: BorderSide(color: scheme.outline),
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: text.labelLarge),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: fieldBorder,
      enabledBorder: fieldBorder,
      helperMaxLines: 3,
      errorMaxLines: 3,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
