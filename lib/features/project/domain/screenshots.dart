import 'dart:convert';

import 'backdrop.dart';

/// What the studio can export. Saved by name, so never rename one.
enum ScreenshotSize { playPhone, iphone, ipad }

/// One screenshot. All sizes share the caption and the background, but each
/// has its own capture, because the devices look different.
class Screenshot {
  const Screenshot({
    required this.background,
    this.caption = '',
    this.captures = const {},
  });

  factory Screenshot.fromJson(Map<String, dynamic> json) => Screenshot(
    background: Backdrop.values.byName(json['background'] as String),
    caption: json['caption'] as String,
    captures: _bySize(json['captures']),
  );

  final Backdrop background;
  final String caption;

  /// Keys of the pictures that the browser stores.
  final Map<ScreenshotSize, String> captures;

  Screenshot copyWith({
    Backdrop? background,
    String? caption,
    Map<ScreenshotSize, String>? captures,
  }) => Screenshot(
    background: background ?? this.background,
    caption: caption ?? this.caption,
    captures: captures ?? this.captures,
  );

  Map<String, dynamic> toJson() => {
    'background': background.name,
    'caption': caption,
    'captures': _byName(captures),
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
      [shot.captures[size], shot.background.name, shot.caption],
  ]);

  ScreenshotSet markExported(ScreenshotSize size, String design) =>
      copyWith(exportedAs: {...exportedAs, size: design});

  ScreenshotSet withShot(int index, Screenshot shot) => copyWith(
    shots: [for (final (i, old) in shots.indexed) i == index ? shot : old],
  );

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
