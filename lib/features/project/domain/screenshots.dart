import 'dart:convert';
import 'dart:ui' show Color;

import '../../../core/colours.dart';
import 'backdrop.dart';
import 'shot_layout.dart';

/// What the studio can export. Saved by name, so never rename one.
enum ScreenshotSize { playPhone, iphone, ipad }

/// One screenshot. All sizes share the texts, colours and layout, but each
/// has its own capture, because the devices look different.
class Screenshot {
  const Screenshot({
    required this.background,
    this.ownBackground,
    this.ownText,
    this.title = '',
    this.caption = '',
    this.layout = const ShotLayout(),
    this.captures = const {},
  });

  factory Screenshot.fromJson(Map<String, dynamic> json) => Screenshot(
    background: Backdrop.values.byName(json['background'] as String),
    // Screenshots saved by an earlier version have none of these.
    ownBackground: colourFrom(json['ownBackground']),
    ownText: colourFrom(json['ownText']),
    title: json['title'] as String? ?? '',
    layout: json['layout'] == null
        ? const ShotLayout()
        : ShotLayout.fromJson(json['layout'] as Map<String, dynamic>),
    caption: json['caption'] as String,
    captures: _bySize(json['captures']),
  );

  final Backdrop background;

  /// Any other colour, used instead of [background].
  final Color? ownBackground;

  /// The colour of the texts. Null picks one that can be read.
  final Color? ownText;

  /// The large line. Without it, the caption is large.
  final String title;
  final String caption;
  final ShotLayout layout;

  /// Keys of the pictures that the browser stores.
  final Map<ScreenshotSize, String> captures;

  /// Whether there is nothing to lose with this screenshot.
  bool get isEmpty =>
      title.isEmpty &&
      caption.isEmpty &&
      captures.isEmpty &&
      ownBackground == null &&
      ownText == null &&
      layout == const ShotLayout();

  /// Shows [preset] or, if there is one, [own]. Keeps the colour of the texts
  /// only if they can still be read on that [shade].
  Screenshot withBackground(
    Backdrop preset, {
    Color? own,
    required Color shade,
  }) => _with(preset, own, keepIfReadable(ownText, shade), layout);

  Screenshot withText(Color? colour) =>
      _with(background, ownBackground, colour, layout);

  /// Takes the colours and the layout of [other].
  Screenshot styledLike(Screenshot other) =>
      _with(other.background, other.ownBackground, other.ownText, other.layout);

  Screenshot _with(
    Backdrop background,
    Color? ownBackground,
    Color? ownText,
    ShotLayout layout,
  ) => Screenshot(
    background: background,
    ownBackground: ownBackground,
    ownText: ownText,
    title: title,
    caption: caption,
    layout: layout,
    captures: captures,
  );

  Screenshot copyWith({
    String? title,
    String? caption,
    ShotLayout? layout,
    Map<ScreenshotSize, String>? captures,
  }) => Screenshot(
    background: background,
    ownBackground: ownBackground,
    ownText: ownText,
    title: title ?? this.title,
    layout: layout ?? this.layout,
    caption: caption ?? this.caption,
    captures: captures ?? this.captures,
  );

  Map<String, dynamic> toJson() => {
    'background': background.name,
    'caption': caption,
    ..._extras,
    'captures': _byName(captures),
  };

  /// What an earlier version did not have, and only if it is used.
  Map<String, dynamic> get _extras => {
    if (ownBackground case final colour?) 'ownBackground': hexOf(colour),
    if (ownText case final colour?) 'ownText': hexOf(colour),
    if (title.isNotEmpty) 'title': title,
    if (layout != const ShotLayout()) 'layout': layout.toJson(),
  };
}

/// The saved work of the screenshot studio.
class ScreenshotSet {
  const ScreenshotSet({
    this.shots = _start,
    this.exportedAs = const {},
    this.iphoneOnly = false,
  });

  factory ScreenshotSet.fromJson(Map<String, dynamic> json) => ScreenshotSet(
    shots: [
      for (final shot in json['shots'] as List<dynamic>)
        Screenshot.fromJson(shot as Map<String, dynamic>),
    ],
    exportedAs: _bySize(json['exportedAs']),
    iphoneOnly: json['iphoneOnly'] as bool,
  );

  static const _start = [
    Screenshot(background: Backdrop.violet),
    Screenshot(background: Backdrop.lavender),
    Screenshot(background: Backdrop.night),
  ];

  final List<Screenshot> shots;

  /// The design last exported at each size, compared in [exportedAt].
  final Map<ScreenshotSize, String> exportedAs;

  /// The user says that the app does not run on iPad.
  final bool iphoneOnly;

  /// The screenshots that have a capture at [size], in order.
  List<Screenshot> readyAt(ScreenshotSize size) => [
    for (final shot in shots)
      if (shot.captures.containsKey(size)) shot,
  ];

  /// How many files were exported at [size]. Zero as soon as one of them
  /// would look different now.
  int exportedAt(ScreenshotSize size) =>
      exportedAs[size] == designAt(size) ? readyAt(size).length : 0;

  /// Everything that changes how the files at [size] look.
  String designAt(ScreenshotSize size) => jsonEncode([
    for (final shot in readyAt(size))
      [
        shot.captures[size],
        shot.background.name,
        shot.caption,
        if (shot._extras.isNotEmpty) shot._extras,
      ],
  ]);

  ScreenshotSet markExported(ScreenshotSize size, String design) =>
      copyWith(exportedAs: {...exportedAs, size: design});

  ScreenshotSet withShot(int index, Screenshot shot) => copyWith(
    shots: [for (final (i, old) in shots.indexed) i == index ? shot : old],
  );

  /// Gives every screenshot the colours and the layout of the one [at].
  ScreenshotSet withStyleOf(int at) =>
      copyWith(shots: [for (final shot in shots) shot.styledLike(shots[at])]);

  ScreenshotSet withNewShot() =>
      copyWith(shots: [...shots, _start[shots.length % _start.length]]);

  ScreenshotSet withoutShot(int index) => copyWith(
    shots: [
      for (final (i, shot) in shots.indexed)
        if (i != index) shot,
    ],
  );

  /// Gives the first of [captures] to the screenshot [at], and the others to
  /// those that have none at [size]. Adds screenshots if there are too few.
  ScreenshotSet withCaptures(
    ScreenshotSize size,
    List<String> captures, {
    required int at,
  }) {
    var set = this;
    for (final (i, capture) in captures.indexed) {
      var index = i == 0
          ? at
          : set.shots.indexWhere((shot) => !shot.captures.containsKey(size));
      if (index < 0) {
        index = set.shots.length;
        set = set.withNewShot();
      }
      final shot = set.shots[index];
      set = set.withShot(
        index,
        shot.copyWith(captures: {...shot.captures, size: capture}),
      );
    }
    return set;
  }

  ScreenshotSet copyWith({
    List<Screenshot>? shots,
    Map<ScreenshotSize, String>? exportedAs,
    bool? iphoneOnly,
  }) => ScreenshotSet(
    shots: shots ?? this.shots,
    exportedAs: exportedAs ?? this.exportedAs,
    iphoneOnly: iphoneOnly ?? this.iphoneOnly,
  );

  Map<String, dynamic> toJson() => {
    'shots': [for (final shot in shots) shot.toJson()],
    'exportedAs': _byName(exportedAs),
    'iphoneOnly': iphoneOnly,
  };
}

Map<ScreenshotSize, String> _bySize(Object? json) => {
  for (final MapEntry(:key, :value) in (json! as Map<String, dynamic>).entries)
    ScreenshotSize.values.byName(key): value as String,
};

Map<String, String> _byName(Map<ScreenshotSize, String> map) => {
  for (final MapEntry(:key, :value) in map.entries) key.name: value,
};
