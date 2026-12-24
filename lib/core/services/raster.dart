import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

Future<ui.Image> decodeImage(Uint8List bytes, {int? maxWidth}) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (w, h) => maxWidth != null && w > maxWidth
        ? ui.TargetImageSize(width: maxWidth)
        : const ui.TargetImageSize(),
  );
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

/// Draws at an exact pixel size and encodes a PNG. With [opaque] the file has
/// no alpha channel, which both stores demand for screenshots.
Future<Uint8List> renderPng(
  int width,
  int height,
  void Function(ui.Canvas canvas, ui.Size size) draw, {
  bool opaque = false,
}) async {
  final recorder = ui.PictureRecorder();
  draw(ui.Canvas(recorder), ui.Size(width.toDouble(), height.toDouble()));
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  picture.dispose();
  try {
    if (!opaque) return await imageToPng(image);
    final rgba = (await image.toByteData())!;
    return encodeOpaquePng(rgba.buffer, width, height);
  } finally {
    image.dispose();
  }
}

Future<Uint8List> imageToPng(ui.Image image) async =>
    (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer
        .asUint8List();

Uint8List encodeOpaquePng(ByteBuffer rgba, int width, int height) {
  final rgb = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: rgba,
    numChannels: 4,
  ).convert(numChannels: 3);
  return img.encodePng(rgb, filter: img.PngFilter.sub);
}
