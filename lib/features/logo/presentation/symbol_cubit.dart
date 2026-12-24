import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/browser/browser.dart';
import '../../../core/images/images.dart';

/// The uploaded symbol, or null while the app uses its initials.
class SymbolCubit extends Cubit<ui.Image?> {
  SymbolCubit(this._browser) : super(null);

  static const _key = 'symbol';

  final Browser _browser;

  /// The app still works without the picture, so a failure is not fatal.
  Future<void> restore() async {
    try {
      final bytes = await _browser.readImage(_key);
      if (bytes != null) emit(await decodeImage(bytes));
    } on Object {
      emit(null);
    }
  }

  /// Shows the picture only once it is stored. Throws if it cannot be.
  Future<void> replace(Uint8List bytes, ui.Image image) async {
    await _browser.writeImage(_key, bytes);
    emit(image);
  }

  Future<void> clear() async {
    await _browser.deleteImage(_key);
    forget();
  }

  /// For a picture that was deleted together with the project.
  void forget() => emit(null);
}
