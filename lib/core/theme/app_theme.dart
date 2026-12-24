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

  /// The shape of a button. It gets a ring around it when it is [picked], like
  /// a swatch, and another one while it has the keyboard's focus.
  ///
  /// The focus ring alone has a contrast of only 2.7:1 with the page, so a
  /// thin [line] around it must stand out from the background.
  WidgetStateProperty<OutlinedBorder> controlShape({
    double? radius,
    bool picked = false,
    Color? line,
  }) => WidgetStateProperty.resolveWith(
    (states) => _ControlShape(
      this,
      borderRadius: BorderRadius.circular(radius ?? controlRadius),
      line: line ?? ink,
      picked: picked,
      focused: states.contains(WidgetState.focused),
    ),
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

class _ControlShape extends RoundedRectangleBorder {
  const _ControlShape(
    this.tokens, {
    required super.borderRadius,
    super.side,
    required this.line,
    required this.picked,
    required this.focused,
  });

  final AppTokens tokens;
  final Color line;
  final bool picked;
  final bool focused;

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    super.paint(canvas, rect, textDirection: textDirection);
    final box = borderRadius.resolve(textDirection).toRRect(rect);
    void ring(double gap, double width, Color colour) => canvas.drawRRect(
      box.inflate(gap + width / 2),
      Paint()
        ..color = colour
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
    if (picked) {
      ring(0, 3, tokens.surface);
      ring(3, 3, tokens.violet);
    }
    if (focused) {
      final gap = picked ? 6.0 : 3.0;
      ring(gap, 3, tokens.lavenderMid);
      ring(gap + 3, 1, line);
    }
  }

  @override
  _ControlShape copyWith({
    BorderSide? side,
    BorderRadiusGeometry? borderRadius,
  }) => _ControlShape(
    tokens,
    borderRadius: borderRadius ?? this.borderRadius,
    side: side ?? this.side,
    line: line,
    picked: picked,
    focused: focused,
  );

  /// The rings show at once, without fading in.
  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => this;

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is _ControlShape &&
      other.line == line &&
      other.picked == picked &&
      other.focused == focused;

  @override
  int get hashCode => Object.hash(super.hashCode, line, picked, focused);
}

extension AppThemeContext on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
  TextTheme get text => Theme.of(this).textTheme;

  /// A size that follows the window [width], like CSS clamp().
  double fluid(double share, double min, double max) =>
      (MediaQuery.sizeOf(this).width * share).clamp(min, max);

  /// A [size] that grows with the text size that the user chose. As the width
  /// where a layout changes, it gives large text the layout of a narrow window.
  double scaled(double size) => MediaQuery.textScalerOf(this).scale(size);

  /// Primary button for tight places.
  ButtonStyle get smallButton => ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(44, 48)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20)),
    textStyle: WidgetStatePropertyAll(
      text.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
    ),
  );

  /// The export button of both studios.
  ButtonStyle get exportButton => smallButton.copyWith(
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 24)),
    textStyle: WidgetStatePropertyAll(
      text.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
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
        shape: t.controlShape(),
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
        shape: t.controlShape(),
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
        (states) =>
            states.contains(WidgetState.focused) ? t.lilac : Colors.transparent,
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
