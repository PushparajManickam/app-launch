enum ImageKind { playIcon, appStoreIcon, featureGraphic }

/// What the validator found in an image file.
class ImageFacts {
  const ImageFacts({
    required this.width,
    required this.height,
    required this.bytes,
    required this.png,
    required this.alpha,
  });

  factory ImageFacts.fromJson(Map<String, dynamic> json) => ImageFacts(
    width: json['width'] as int,
    height: json['height'] as int,
    bytes: json['bytes'] as int,
    png: json['png'] as bool,
    alpha: json['alpha'] as bool,
  );

  final int width;
  final int height;
  final int bytes;

  /// False for a JPEG.
  final bool png;

  /// The file stores transparency, even if every pixel is solid.
  final bool alpha;

  Map<String, dynamic> toJson() => {
    'width': width,
    'height': height,
    'bytes': bytes,
    'png': png,
    'alpha': alpha,
  };
}
