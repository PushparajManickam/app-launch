import 'package:material_ui/material_ui.dart';

/// Every colour and radius in the app. Change the look here and nowhere else.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens();

  Color get surface => const Color(0xFFFFFFFF);
  Color get lavender => const Color(0xFFE6DEFA);
  Color get lavenderPale => const Color(0xFFF6F3FD);
  Color get lavenderTint => const Color(0xFFEFE9FC);
  Color get navActive => const Color(0xFFE0D5FA);
  Color get line => const Color(0xFFD9CEF7);
  Color get lavenderStrong => const Color(0xFFC9B8F5);
  Color get lavenderMid => const Color(0xFFA78FEA);
  Color get lilac => const Color(0xFF8A6FDB);

  /// Screenshot background: [lilac] is too light behind white text.
  Color get lilacDeep => const Color(0xFF7657CF);
  Color get violet => const Color(0xFF5B3FB8);
  Color get violetDark => const Color(0xFF432C91);
  Color get ink => const Color(0xFF2A1F4A);
  Color get inkSoft => const Color(0xFF43366B);
  Color get muted => const Color(0xFF5A4F78);
  Color get warnBg => const Color(0xFFFFEFD9);
  Color get warnText => const Color(0xFF7A3B00);

  double get controlRadius => 14;
  double get cardRadius => 20;
  double get panelRadius => 28;
  double get bannerRadius => 32;

  TextStyle heading(
    double size, {
    FontWeight weight = FontWeight.w600,
    double height = 1.1,
    Color? color,
  }) => TextStyle(
    fontFamily: 'Gabarito',
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: size * -0.02,
    color: color ?? ink,
  );

  /// Primary button for violet or lavender backgrounds.
  ButtonStyle get lightButton => ButtonStyle(
    backgroundColor: WidgetStatePropertyAll(surface),
    foregroundColor: WidgetStatePropertyAll(violetDark),
  );

  /// Text button without the link underline, such as a menu entry.
  ButtonStyle plainLink(TextStyle style, Color color) => ButtonStyle(
    foregroundColor: WidgetStatePropertyAll(color),
    textStyle: WidgetStatePropertyAll(style),
  );

  // There is one theme, so there is nothing to vary or blend.
  @override
  AppTokens copyWith() => this;

  @override
  AppTokens lerp(AppTokens? other, double t) => this;
}

extension AppThemeContext on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
  TextTheme get text => Theme.of(this).textTheme;

  /// A size that follows the window [width], like CSS clamp().
  double fluid(double share, double min, double max) =>
      (MediaQuery.sizeOf(this).width * share).clamp(min, max);

  /// Primary button for tight places.
  ButtonStyle get smallButton => ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(44, 48)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20)),
    textStyle: WidgetStatePropertyAll(
      text.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
    ),
  );
}

const codeFont = 'Fira Code';

ThemeData buildTheme() {
  const t = AppTokens();

  TextStyle body(double size, FontWeight weight, Color color) => TextStyle(
    fontFamily: 'Albert Sans',
    fontSize: size,
    fontWeight: weight,
    height: 1.5,
    letterSpacing: 0,
    color: color,
  );

  final shape = WidgetStatePropertyAll(
    RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(t.controlRadius),
    ),
  );
  final focusRing = WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.focused)
        // strokeAlign 3 leaves a 3 px gap between control and ring.
        ? BorderSide(color: t.lavenderMid, width: 3, strokeAlign: 3)
        : null,
  );
  OutlineInputBorder inputBorder(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(t.controlRadius),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    colorScheme: ColorScheme.light(
      primary: t.violet,
      onPrimary: t.surface,
      secondary: t.violetDark,
      onSecondary: t.surface,
      surface: t.surface,
      onSurface: t.ink,
      onSurfaceVariant: t.muted,
      outline: t.lavenderMid,
      outlineVariant: t.line,
      error: t.warnText,
      onError: t.surface,
    ),
    scaffoldBackgroundColor: t.surface,
    fontFamily: 'Albert Sans',
    splashFactory: NoSplash.splashFactory,
    // Every control is at least 44 px, as designed. By default Flutter takes
    // 8 px off each one in desktop browsers.
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    textTheme: TextTheme(
      displayLarge: t.heading(78, weight: FontWeight.w700, height: 1),
      headlineLarge: t.heading(40, weight: FontWeight.w700, height: 1.05),
      headlineMedium: t.heading(32),
      headlineSmall: t.heading(24, height: 1.2),
      titleLarge: t.heading(22, weight: FontWeight.w700, height: 1.2),
      titleMedium: body(18, FontWeight.w600, t.ink),
      bodyLarge: body(17, FontWeight.w400, t.ink),
      bodyMedium: body(16, FontWeight.w400, t.ink),
      labelLarge: body(18, FontWeight.w600, t.ink),
    ),
    hoverColor: Colors.transparent,
    focusColor: Colors.transparent,
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(44, 56)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 28),
        ),
        elevation: const WidgetStatePropertyAll(0),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        textStyle: WidgetStatePropertyAll(body(18, FontWeight.w600, t.ink)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? t.lavender
              : states.contains(WidgetState.hovered)
              ? t.violetDark
              : t.violet,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.disabled) ? t.muted : t.surface,
        ),
        shape: shape,
        side: focusRing,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        textStyle: WidgetStatePropertyAll(
          body(
            17,
            FontWeight.w600,
            t.violet,
          ).copyWith(decoration: TextDecoration.underline),
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.hovered) ? t.violetDark : t.violet,
        ),
        shape: shape,
        side: focusRing,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: t.surface,
      contentPadding: const EdgeInsets.all(18),
      helperStyle: body(16, FontWeight.w400, t.muted),
      errorStyle: body(16, FontWeight.w400, t.warnText),
      helperMaxLines: 3,
      errorMaxLines: 3,
      enabledBorder: inputBorder(t.lavenderMid, 2),
      focusedBorder: inputBorder(t.violet, 3),
      errorBorder: inputBorder(t.warnText, 2),
      focusedErrorBorder: inputBorder(t.warnText, 3),
    ),
    sliderTheme: SliderThemeData(
      inactiveTrackColor: t.lavenderMid,
      tickMarkShape: SliderTickMarkShape.noTickMark,
      overlayColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? t.lavenderMid
            : Colors.transparent,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      side: BorderSide(color: t.muted, width: 1.5),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.surface,
      elevation: 0,
      titleTextStyle: t.heading(24, height: 1.2),
      contentTextStyle: body(17, FontWeight.w400, t.muted),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(t.panelRadius),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: t.warnBg,
      contentTextStyle: body(16, FontWeight.w500, t.warnText),
      elevation: 0,
    ),
    extensions: const [t],
  );
}
