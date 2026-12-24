import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef PickedFile = ({String name, Uint8List bytes});

final fileServiceProvider = Provider((ref) => const FileService());

/// The only place that touches the browser's file dialogs.
class FileService {
  const FileService();

  Future<List<PickedFile>> pickImages() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    return [
      for (final f in files) (name: f.name, bytes: await f.readAsBytes()),
    ];
  }

  Future<PickedFile?> pickImage() async {
    final f = await FilePicker.pickFile(type: FileType.image);
    return f == null ? null : (name: f.name, bytes: await f.readAsBytes());
  }

  Future<void> saveZip(String fileName, Map<String, List<int>> files) async {
    final archive = Archive();
    files.forEach(
      (path, bytes) => archive.addFile(ArchiveFile.bytes(path, bytes)),
    );
    await FilePicker.saveFile(
      fileName: fileName,
      bytes: ZipEncoder().encodeBytes(archive),
      mimeType: 'application/zip',
    );
  }
}
