import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/browser/browser.dart';
import '../../../core/images/images.dart';
import '../../../core/theme/app_theme.dart';
import '../../project/domain/screenshots.dart';
import 'screenshot_art.dart';

/// One screenshot as it will be exported. Loads its capture by itself.
class ScreenshotPreview extends StatefulWidget {
  const ScreenshotPreview({
    super.key,
    required this.size,
    required this.shot,
    this.onLost,
  });

  final ScreenshotSize size;
  final Screenshot shot;

  /// Gets the key of a capture that the browser no longer has.
  final ValueChanged<String>? onLost;

  @override
  State<ScreenshotPreview> createState() => _ScreenshotPreviewState();
}

class _ScreenshotPreviewState extends State<ScreenshotPreview> {
  /// The key that [_capture] was loaded for.
  String? _key;
  ui.Image? _capture;
  bool _lost = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(ScreenshotPreview old) {
    super.didUpdateWidget(old);
    unawaited(_load());
  }

  @override
  void dispose() {
    _capture?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final key = widget.shot.captures[widget.size];
    if (key == _key) return;
    _key = key;
    _capture?.dispose();
    _capture = null;
    _lost = false;
    if (key == null) return;
    ui.Image? image;
    try {
      final bytes = await context.read<Browser>().readImage(key);
      // Ten full captures would fill hundreds of megabytes.
      if (bytes != null) image = await decodeImage(bytes, maxWidth: 800);
    } on Object {
      // The same to the user as a picture that is gone.
    }
    if (!mounted || key != _key) return image?.dispose();
    setState(() {
      _capture = image;
      _lost = image == null;
    });
    if (_lost) widget.onLost?.call(key);
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _PreviewPainter(
        ScreenshotArt(
          context.tokens,
          widget.size,
          widget.shot,
          _capture,
          empty: _key == null || _lost,
        ),
      ),
      child: const SizedBox.expand(),
    ),
  );
}

class _PreviewPainter extends CustomPainter {
  /// Repaints when the browser has loaded a font for a caption's script.
  _PreviewPainter(this.art)
    : super(repaint: PaintingBinding.instance.systemFonts);

  final ScreenshotArt art;

  @override
  void paint(Canvas canvas, Size size) => art.paint(canvas, size.width);

  @override
  bool shouldRepaint(_PreviewPainter old) => old.art.scene != art.scene;
}
