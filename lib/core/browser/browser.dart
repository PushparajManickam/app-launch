import 'dart:typed_data';

typedef PickedFile = ({String name, Uint8List bytes});

/// What the app needs from the web page around it. Tests use a fake.
abstract interface class Browser {
  /// Null if the user cancels. [accept] lists the MIME types to offer.
  Future<PickedFile?> pickFile(String accept);

  /// Lets the user choose several files. Empty if they cancel.
  Future<List<PickedFile>> pickFiles(String accept);

  void download(String name, Uint8List bytes);

  /// Compresses to the zlib format without blocking the page.
  Future<Uint8List> deflate(Uint8List bytes);

  Future<Uint8List?> readImage(String key);

  Future<void> writeImage(String key, Uint8List bytes);

  Future<void> deleteImage(String key);

  /// Deletes every stored picture.
  Future<void> deleteImages();
}
