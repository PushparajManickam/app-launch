import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'browser.dart';

/// Files through the page, images in IndexedDB. Only main.dart imports this,
/// because `package:web` does not compile for tests.
class WebBrowser implements Browser {
  static const _images = 'images';

  @override
  Future<PickedFile?> pickFile(String accept) async =>
      (await _pick(accept, several: false)).firstOrNull;

  @override
  Future<List<PickedFile>> pickFiles(String accept) =>
      _pick(accept, several: true);

  Future<List<PickedFile>> _pick(String accept, {required bool several}) async {
    final closed = Completer<void>();
    final input = web.HTMLInputElement()
      ..type = 'file'
      ..accept = accept
      ..multiple = several
      ..hidden = true.toJS;
    final done = ((web.Event _) {
      closed.complete();
    }).toJS;
    input
      ..onchange = done
      ..oncancel = done;
    // Safari ignores the click if the input is not in the page.
    web.document.body!.append(input);
    input.click();
    await closed.future;
    input.remove();
    return [
      for (var i = 0; i < (input.files?.length ?? 0); i++)
        await _read(input.files!.item(i)!),
    ];
  }

  Future<PickedFile> _read(web.File file) async {
    try {
      final buffer = await file.arrayBuffer().toDart;
      return (name: file.name, bytes: buffer.toDart.asUint8List());
    } on Object {
      // Empty bytes fail the image check, which tells the user.
      return (name: file.name, bytes: Uint8List(0));
    }
  }

  @override
  void download(String name, Uint8List bytes) {
    final url = web.URL.createObjectURL(web.Blob([bytes.toJS].toJS));
    final link = web.HTMLAnchorElement()
      ..href = url
      ..download = name;
    web.document.body!.append(link);
    link
      ..click()
      ..remove();
    // The download starts after this call, so the link must outlive it.
    Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
  }

  @override
  Future<Uint8List> deflate(Uint8List bytes) async {
    final zlib = web.CompressionStream('deflate');
    final stream = web.Blob([bytes.toJS].toJS).stream().pipeThrough(
      web.ReadableWritablePair(
        readable: zlib.readable,
        writable: zlib.writable,
      ),
    );
    final buffer = await web.Response(stream).arrayBuffer().toDart;
    return buffer.toDart.asUint8List();
  }

  @override
  Future<Uint8List?> readImage(String key) async {
    final request = (await _transaction('readonly'))
        .objectStore(_images)
        .get(key.toJS);
    await _finish(request);
    return (request.result as JSUint8Array?)?.toDart;
  }

  @override
  Future<void> writeImage(String key, Uint8List bytes) =>
      _change((store) => store.put(bytes.toJS, key.toJS));

  @override
  Future<void> deleteImage(String key) =>
      _change((store) => store.delete(key.toJS));

  @override
  Future<void> deleteImages() => _change((store) => store.clear());

  Future<void> _change(void Function(web.IDBObjectStore store) change) async {
    final transaction = await _transaction('readwrite');
    final done = Completer<void>();
    transaction
      ..oncomplete = ((web.Event _) {
        done.complete();
      }).toJS
      ..onabort = ((web.Event _) {
        done.completeError(StateError('${transaction.error?.message}'));
      }).toJS;
    change(transaction.objectStore(_images));
    await done.future;
  }

  Future<web.IDBTransaction> _transaction(String mode) async =>
      (await (_database ??= _open())).transaction(_images.toJS, mode);

  Future<web.IDBDatabase>? _database;

  Future<web.IDBDatabase> _open() async {
    try {
      final request = web.window.indexedDB.open('app_launch', 1);
      request.onupgradeneeded = ((web.Event _) {
        (request.result! as web.IDBDatabase).createObjectStore(_images);
      }).toJS;
      await _finish(request);
      return request.result! as web.IDBDatabase;
    } on Object {
      // Try again next time instead of keeping the failure.
      _database = null;
      rethrow;
    }
  }

  Future<void> _finish(web.IDBRequest request) {
    final done = Completer<void>();
    request
      ..onsuccess = ((web.Event _) {
        done.complete();
      }).toJS
      ..onerror = ((web.Event _) {
        done.completeError(StateError('${request.error?.message}'));
      }).toJS;
    return done.future;
  }
}
