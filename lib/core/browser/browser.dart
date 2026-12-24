import 'dart:typed_data';

typedef PickedFile = ({String name, Uint8List bytes});

/// What the app needs from the web page around it. Tests use a fake.
abstract interface class Browser {
  /// Null if the user cancels. [accept] lists the MIME types to offer.
  Future<PickedFile?> pickFile(String accept);

  void download(String name, Uint8List bytes);

  Future<Uint8List?> readImage(String key);

  Future<void> writeImage(String key, Uint8List bytes);

  Future<void> deleteImages();
}
