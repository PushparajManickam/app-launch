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
  Future<PickedFile?> pickFile(String accept) async {
    final picked = Completer<web.File?>();
    final input = web.HTMLInputElement()
      ..type = 'file'
      ..accept = accept
      ..hidden = true.toJS;
    input
      ..onchange = ((web.Event _) {
        picked.complete(input.files?.item(0));
      }).toJS
      ..oncancel = ((web.Event _) {
        picked.complete(null);
      }).toJS;
    // Safari ignores the click if the input is not in the page.
    web.document.body!.append(input);
    input.click();
    final file = await picked.future;
    input.remove();
    if (file == null) return null;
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
