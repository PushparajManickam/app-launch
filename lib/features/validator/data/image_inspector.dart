import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../project/domain/image_facts.dart';

/// Null if [bytes] are not a PNG or JPEG image that opens.
Future<ImageFacts?> inspectImage(Uint8List bytes) async {
  final png = _startsWith(bytes, const [0x89, 0x50, 0x4E, 0x47]);
  if (!png && !_startsWith(bytes, const [0xFF, 0xD8, 0xFF])) return null;
  try {
    final image = await decodeImage(bytes);
    final facts = ImageFacts(
      width: image.width,
      height: image.height,
      bytes: bytes.length,
      png: png,
      alpha: png && _storesAlpha(bytes),
    );
    image.dispose();
    return facts;
  } on Object {
    return null;
  }
}

Future<ui.Image> decodeImage(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}

bool _startsWith(Uint8List bytes, List<int> start) =>
    bytes.length >= start.length &&
    Iterable<int>.generate(start.length).every((i) => bytes[i] == start[i]);

/// Reads the PNG header: https://www.w3.org/TR/png-3/#5DataRep
bool _storesAlpha(Uint8List bytes) {
  const alphaColourTypes = {4, 6};
  if (alphaColourTypes.contains(bytes[25])) return true;
  // The other types can still have a transparency chunk before the pixels.
  final data = ByteData.sublistView(bytes);
  for (var at = 8; at + 8 <= bytes.length; at += data.getUint32(at) + 12) {
    final type = String.fromCharCodes(bytes, at + 4, at + 8);
    if (type == 'tRNS') return true;
    if (type == 'IDAT') return false;
  }
  return false;
}
