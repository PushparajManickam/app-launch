enum LogoBackground {
  violet('Violet'),
  lavender('Lavender'),
  white('White'),
  night('Night'),
  lilac('Lilac');

  const LogoBackground(this.label);

  final String label;
}

/// The saved choices from the logo studio.
class Logo {
  const Logo({
    this.background = LogoBackground.violet,
    this.size = 100,
    this.hasSymbol = false,
    this.exportedAs = '',
  });

  factory Logo.fromJson(Map<String, dynamic> json) => Logo(
    background: LogoBackground.values.byName(json['background'] as String),
    size: json['size'] as int,
    hasSymbol: json['hasSymbol'] as bool,
    exportedAs: json['exportedAs'] as String,
  );

  final LogoBackground background;

  /// Percent. At 100 the symbol's box is as wide as Android's safe zone.
  final int size;

  /// True for an uploaded picture, false for the app's initials.
  final bool hasSymbol;

  /// The design that was last exported, compared in Project.iconsExported.
  final String exportedAs;

  Logo copyWith({
    LogoBackground? background,
    int? size,
    bool? hasSymbol,
    String? exportedAs,
  }) => Logo(
    background: background ?? this.background,
    size: size ?? this.size,
    hasSymbol: hasSymbol ?? this.hasSymbol,
    exportedAs: exportedAs ?? this.exportedAs,
  );

  Map<String, dynamic> toJson() => {
    'background': background.name,
    'size': size,
    'hasSymbol': hasSymbol,
    'exportedAs': exportedAs,
  };
}
