/// Where the texts of a screenshot go. Saved by name, so never rename one.
enum TextPlace {
  above('Above'),
  below('Below');

  const TextPlace(this.label);

  final String label;
}

/// Saved by name, so never rename one.
enum TextSide {
  left('Left'),
  center('Center'),
  right('Right');

  const TextSide(this.label);

  final String label;
}

/// How far a part moves from its usual place, in percent of the picture's
/// width and height. Positive values go right and down.
typedef Shift = ({int x, int y});

const maxShift = 100;
const minDeviceSize = 40;
const maxDeviceSize = 160;

/// Where the parts of a screenshot are.
class ShotLayout {
  const ShotLayout({
    this.place = TextPlace.above,
    this.side = TextSide.left,
    this.title = (x: 0, y: 0),
    this.caption = (x: 0, y: 0),
    this.device = (x: 0, y: 0),
    this.deviceSize = 100,
  });

  factory ShotLayout.fromJson(Map<String, dynamic> json) => ShotLayout(
    place: TextPlace.values.byName(json['place'] as String),
    side: TextSide.values.byName(json['side'] as String),
    title: _shift(json['title']),
    caption: _shift(json['caption']),
    device: _shift(json['device']),
    deviceSize: json['deviceSize'] as int,
  );

  final TextPlace place;
  final TextSide side;
  final Shift title;
  final Shift caption;
  final Shift device;

  /// Percent of the usual size.
  final int deviceSize;

  ShotLayout copyWith({
    TextPlace? place,
    TextSide? side,
    Shift? title,
    Shift? caption,
    Shift? device,
    int? deviceSize,
  }) => ShotLayout(
    place: place ?? this.place,
    side: side ?? this.side,
    title: title ?? this.title,
    caption: caption ?? this.caption,
    device: device ?? this.device,
    deviceSize: deviceSize ?? this.deviceSize,
  );

  Map<String, dynamic> toJson() => {
    'place': place.name,
    'side': side.name,
    'title': [title.x, title.y],
    'caption': [caption.x, caption.y],
    'device': [device.x, device.y],
    'deviceSize': deviceSize,
  };

  (TextPlace, TextSide, Shift, Shift, Shift, int) get _all =>
      (place, side, title, caption, device, deviceSize);

  @override
  bool operator ==(Object other) => other is ShotLayout && other._all == _all;

  @override
  int get hashCode => _all.hashCode;
}

Shift _shift(Object? json) {
  final [x as int, y as int] = json! as List<dynamic>;
  return (x: x, y: y);
}
