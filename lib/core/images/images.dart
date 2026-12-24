import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';

/// Opens a picture. One wider than [maxWidth] is scaled down to it.
Future<ui.Image> decodeImage(Uint8List bytes, {int? maxWidth}) async {
  final codec = await ui.instantiateImageCodec(
    bytes,
    targetWidth: maxWidth,
    allowUpscaling: false,
  );
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}

Future<ui.Image> drawImage(
  int width,
  int height,
  void Function(ui.Canvas canvas) paint,
) async {
  final recorder = ui.PictureRecorder();
  paint(ui.Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  picture.dispose();
  return image;
}

Future<Uint8List> pngOf(ui.Image image) async => Uint8List.sublistView(
  (await image.toByteData(format: ui.ImageByteFormat.png))!,
);

/// A PNG without an alpha channel. Flutter always writes one, and the App Store
/// rejects it.
///
/// [deflate] should be the browser's own: compressing in Dart would freeze the
/// page for seconds. The format: https://www.w3.org/TR/png-3/
Future<Uint8List> opaquePngOf(
  ui.Image image,
  Future<Uint8List> Function(Uint8List bytes) deflate,
) async {
  final ui.Image(:width, :height) = image;
  final pixels = Uint8List.sublistView((await image.toByteData())!);
  final stride = width * 4;
  final rows = Uint8List((width * 3 + 1) * height);
  var to = 0;
  for (var y = 0; y < height; y++) {
    // Filter 2 stores the difference to the row above, so flat areas become
    // zeros and compress well.
    rows[to++] = 2;
    for (var from = y * stride; from < (y + 1) * stride; from += 4) {
      for (var channel = from; channel < from + 3; channel++) {
        rows[to++] = pixels[channel] - (y == 0 ? 0 : pixels[channel - stride]);
      }
    }
  }

  final header = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8) // bits per channel
    ..setUint8(9, 2); // red, green and blue only
  final file = BytesBuilder()
    ..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  void chunk(String type, Uint8List data) {
    final body = Uint8List.fromList([...type.codeUnits, ...data]);
    file
      ..add(_uint32(data.length))
      ..add(body)
      ..add(_uint32(getCrc32(body)));
  }

  chunk('IHDR', Uint8List.sublistView(header));
  chunk('IDAT', await deflate(rows));
  chunk('IEND', Uint8List(0));
  return file.takeBytes();
}

Uint8List _uint32(int value) =>
    Uint8List.sublistView(ByteData(4)..setUint32(0, value));

/// A ZIP of files that are compressed already, such as PNGs.
Uint8List zipFiles(Map<String, Uint8List> files) {
  final archive = Archive();
  for (final MapEntry(key: name, value: bytes) in files.entries) {
    archive.add(ArchiveFile.noCompress(name, bytes.length, bytes));
  }
  return ZipEncoder().encodeBytes(archive);
}
