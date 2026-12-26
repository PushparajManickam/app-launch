import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/browser/browser.dart';
import '../../../core/colours.dart';
import '../../../core/images/images.dart';
import '../../project/domain/project.dart';

/// An uploaded logo with its main colours, the most important one first.
typedef LogoPicture = ({ui.Image image, List<ui.Color> colours});

/// The uploaded logos by project id. A project that uses its initials, or whose
/// picture is lost, has none.
class SymbolCubit extends Cubit<Map<String, LogoPicture>> {
  SymbolCubit(this._browser) : super(const {});

  final Browser _browser;

  /// The app still works without a picture, so a failure is not fatal.
  Future<void> restore(Iterable<Project> projects) async {
    // Returning Future.wait itself would make this a Future<List<void>> at
    // runtime, and the timeout in main.dart would then throw.
    await Future.wait([
      for (final project in projects)
        if (project.logo.hasSymbol) _restore(project),
    ]);
  }

  Future<void> _restore(Project project) async {
    try {
      final bytes = await _browser.readImage(project.symbolKey);
      if (bytes != null) await _show(project, await decodeImage(bytes));
    } on Object {
      // The logo studio says that the picture is gone.
    }
  }

  /// Shows the picture only once it is stored. Throws if it cannot be.
  Future<void> replace(Project project, Uint8List bytes, ui.Image image) async {
    await _browser.writeImage(project.symbolKey, bytes);
    await _show(project, image);
  }

  Future<void> clear(Project project) async {
    await _browser.deleteImage(project.symbolKey);
    forget(project);
  }

  /// For a picture that was deleted together with its project.
  void forget(Project project) => emit({...state}..remove(project.id));

  Future<void> _show(Project project, ui.Image image) async {
    final picture = (image: image, colours: await _coloursOf(image));
    emit({...state, project.id: picture});
  }
}

Future<List<ui.Color>> _coloursOf(ui.Image image) async {
  // Small enough to be quick, and large enough for thin lines.
  const width = 96;
  final small = await drawImage(
    width,
    width,
    (canvas) => canvas.drawImageRect(
      image,
      ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      ui.Rect.fromLTWH(0, 0, width.toDouble(), width.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    ),
  );
  final pixels = Uint8List.sublistView((await small.toByteData())!);
  small.dispose();
  return dominantColours(pixels);
}
