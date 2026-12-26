import 'dart:ui' show Color;

import '../../../core/colours.dart';
import 'backdrop.dart';

/// The saved choices from the logo studio.
class Logo {
  const Logo({
    this.background = Backdrop.violet,
    this.ownBackground,
    this.ownInitials,
    this.size = 100,
    this.hasSymbol = false,
    this.exportedAs = '',
  });

  factory Logo.fromJson(Map<String, dynamic> json) => Logo(
    background: Backdrop.values.byName(json['background'] as String),
    ownBackground: colourFrom(json['ownBackground']),
    ownInitials: colourFrom(json['ownInitials']),
    size: json['size'] as int,
    hasSymbol: json['hasSymbol'] as bool,
    exportedAs: json['exportedAs'] as String,
  );

  final Backdrop background;

  /// Any other colour, used instead of [background].
  final Color? ownBackground;

  /// The colour of the initials. Null picks one that can be read.
  final Color? ownInitials;

  /// Percent. At 100 the symbol's box is as wide as Android's safe zone.
  final int size;

  /// True for an uploaded picture, false for the app's initials.
  final bool hasSymbol;

  /// The design that was last exported, compared in Project.iconsExported.
  final String exportedAs;

  /// Shows [preset] or, if there is one, [own]. Keeps the colour of the
  /// initials only if they can still be read on that [shade].
  Logo withBackground(Backdrop preset, {Color? own, required Color shade}) =>
      Logo(
        background: preset,
        ownBackground: own,
        ownInitials: keepIfReadable(ownInitials, shade),
        size: size,
        hasSymbol: hasSymbol,
        exportedAs: exportedAs,
      );

  Logo withInitials(Color? colour) => Logo(
    background: background,
    ownBackground: ownBackground,
    ownInitials: colour,
    size: size,
    hasSymbol: hasSymbol,
    exportedAs: exportedAs,
  );

  Logo copyWith({int? size, bool? hasSymbol, String? exportedAs}) => Logo(
    background: background,
    ownBackground: ownBackground,
    ownInitials: ownInitials,
    size: size ?? this.size,
    hasSymbol: hasSymbol ?? this.hasSymbol,
    exportedAs: exportedAs ?? this.exportedAs,
  );

  Map<String, dynamic> toJson() => {
    'background': background.name,
    if (ownBackground case final colour?) 'ownBackground': hexOf(colour),
    if (ownInitials case final colour?) 'ownInitials': hexOf(colour),
    'size': size,
    'hasSymbol': hasSymbol,
    'exportedAs': exportedAs,
  };
}
