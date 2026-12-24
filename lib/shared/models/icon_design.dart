enum GlyphKind { letters, symbol, image }

/// Everything needed to redraw an app icon at any size. Colours are ARGB ints.
class IconDesign {
  const IconDesign({
    this.background = 0xFF0F4F47,
    this.backgroundEnd,
    this.foreground = 0xFFFFFFFF,
    this.kind = GlyphKind.letters,
    this.letters = 'A',
    this.symbol = 'rocket',
    this.imageBase64,
    this.scale = 0.6,
  });

  factory IconDesign.fromJson(Map<String, dynamic> json) => IconDesign(
    background: json['background'] as int,
    backgroundEnd: json['backgroundEnd'] as int?,
    foreground: json['foreground'] as int,
    kind: GlyphKind.values.byName(json['kind'] as String),
    letters: json['letters'] as String,
    symbol: json['symbol'] as String,
    imageBase64: json['imageBase64'] as String?,
    scale: (json['scale'] as num).toDouble(),
  );

  /// A sensible first icon: the app's initial on the given colour.
  factory IconDesign.forName(String name, {int background = 0xFF0F4F47}) =>
      IconDesign(
        background: background,
        foreground: _isLight(background) ? 0xFF241900 : 0xFFFFFFFF,
        letters: name.trim().isEmpty
            ? 'A'
            : String.fromCharCode(name.trim().runes.first).toUpperCase(),
      );

  static bool _isLight(int argb) =>
      0.299 * (argb >> 16 & 0xFF) +
          0.587 * (argb >> 8 & 0xFF) +
          0.114 * (argb & 0xFF) >
      150;

  final int background;

  /// Bottom colour of a vertical gradient, or null for a flat background.
  final int? backgroundEnd;
  final int foreground;
  final GlyphKind kind;
  final String letters;
  final String symbol;
  final String? imageBase64;

  /// Glyph box as a fraction of the visible icon.
  final double scale;

  IconDesign copyWith({
    int? background,
    int? Function()? backgroundEnd,
    int? foreground,
    GlyphKind? kind,
    String? letters,
    String? symbol,
    String? imageBase64,
    double? scale,
  }) => IconDesign(
    background: background ?? this.background,
    backgroundEnd: backgroundEnd == null ? this.backgroundEnd : backgroundEnd(),
    foreground: foreground ?? this.foreground,
    kind: kind ?? this.kind,
    letters: letters ?? this.letters,
    symbol: symbol ?? this.symbol,
    imageBase64: imageBase64 ?? this.imageBase64,
    scale: scale ?? this.scale,
  );

  Map<String, dynamic> toJson() => {
    'background': background,
    'backgroundEnd': backgroundEnd,
    'foreground': foreground,
    'kind': kind.name,
    'letters': letters,
    'symbol': symbol,
    'imageBase64': imageBase64,
    'scale': scale,
  };
}
