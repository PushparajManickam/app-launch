import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/file_service.dart';
import '../../core/services/projects.dart';
import '../../core/services/raster.dart';
import '../../core/utils/validators.dart';
import '../../shared/models/app_project.dart';
import '../../shared/models/icon_design.dart';
import '../../shared/widgets/common.dart';
import 'icon_exporter.dart';
import 'icon_painter.dart';

class IconStudioPage extends ConsumerStatefulWidget {
  const IconStudioPage({super.key, required this.project});
  final AppProject project;

  @override
  ConsumerState<IconStudioPage> createState() => _IconStudioPageState();
}

class _IconStudioPageState extends ConsumerState<IconStudioPage> {
  late var _design =
      widget.project.icon ?? IconDesign.forName(widget.project.name);
  late final _letters = TextEditingController(text: _design.letters);
  bool _busy = false;

  @override
  void dispose() {
    _letters.dispose();
    super.dispose();
  }

  void _change(IconDesign next, {bool save = true}) {
    setState(() => _design = next);
    if (save) {
      ref
          .read(projectsProvider.notifier)
          .edit(widget.project.id, (p) => p.copyWith(icon: next));
    }
  }

  Future<void> _pickLogo() async {
    try {
      final file = await ref.read(fileServiceProvider).pickImage();
      if (file == null) return;
      // 512 px keeps the logo sharp and inside the browser's storage quota.
      final image = await decodeImage(file.bytes, maxWidth: 512);
      final png = await imageToPng(image);
      image.dispose();
      if (!mounted) return;
      _change(
        _design.copyWith(kind: GlyphKind.image, imageBase64: base64Encode(png)),
      );
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'That file could not be read. Use a PNG, JPEG or WebP image.',
        );
      }
    }
  }

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      await GoogleFonts.pendingFonts();
      final files = await buildIconFiles(_design);
      await ref
          .read(fileServiceProvider)
          .saveZip('${slug(widget.project.name)}-icons.zip', files);
      if (!mounted) return;
      _change(_design); // Exporting the suggested icon counts as choosing it.
      showMessage(context, 'Downloaded ${files.length} files');
    } catch (e) {
      if (mounted) showMessage(context, 'The icons were not exported: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      title: 'Icon studio',
      intro:
          'Design once and download every size Android, iOS and both '
          'stores ask for. Changes save as you go.',
      actions: [
        FilledButton.icon(
          onPressed: _busy ? null : _export,
          icon: const Icon(Icons.download, size: 20),
          label: Text(_busy ? 'Preparing files…' : 'Download icons'),
        ),
      ],
      children: [
        TwoPane(
          firstFlex: 5,
          secondFlex: 6,
          first: _preview(context),
          second: _controls(context),
        ),
      ],
    );
  }

  Widget _preview(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final contrast = _contrast(
      Color(_design.foreground),
      Color(_design.background),
    );
    return Panel(
      child: Column(
        children: [
          IconPreview(design: _design, size: 200, mask: IconMask.squircle),
          const SizedBox(height: 28),
          Wrap(
            spacing: 24,
            runSpacing: 16,
            alignment: WrapAlignment.center,
            children: [
              for (final mask in IconMask.values)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconPreview(design: _design, size: 64, mask: mask),
                    const SizedBox(height: 8),
                    Text(mask.label, style: text.labelSmall),
                  ],
                ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 64,
                    child: Center(
                      child: IconPreview(design: _design, size: 24),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Settings size', style: text.labelSmall),
                ],
              ),
            ],
          ),
          if (_design.kind != GlyphKind.image && contrast < 3) ...[
            const SizedBox(height: 20),
            Text(
              'The symbol is hard to see on this background. Pick colours that '
              'differ more in brightness.',
              style: text.bodyMedium!.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ],
      ),
    );
  }

  static double _contrast(Color a, Color b) {
    final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
    return x > y ? x / y : y / x;
  }

  Widget _controls(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<GlyphKind>(
          segments: const [
            ButtonSegment(value: GlyphKind.letters, label: Text('Letters')),
            ButtonSegment(value: GlyphKind.symbol, label: Text('Symbol')),
            ButtonSegment(value: GlyphKind.image, label: Text('Your logo')),
          ],
          selected: {_design.kind},
          onSelectionChanged: (s) =>
              s.first == GlyphKind.image && _design.imageBase64 == null
              ? _pickLogo()
              : _change(_design.copyWith(kind: s.first)),
        ),
        const SizedBox(height: 20),
        switch (_design.kind) {
          GlyphKind.letters => SizedBox(
            width: 200,
            child: TextField(
              controller: _letters,
              decoration: const InputDecoration(
                labelText: 'One or two letters',
              ),
              inputFormatters: [LengthLimitingTextInputFormatter(2)],
              onChanged: (v) => _change(_design.copyWith(letters: v)),
            ),
          ),
          GlyphKind.symbol => Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final MapEntry(key: name, value: icon)
                  in iconSymbols.entries)
                IconButton(
                  tooltip: name,
                  isSelected: _design.symbol == name,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    backgroundColor: _design.symbol == name
                        ? scheme.primaryContainer
                        : null,
                  ),
                  onPressed: () => _change(_design.copyWith(symbol: name)),
                  icon: Icon(icon),
                ),
            ],
          ),
          GlyphKind.image => OutlinedButton.icon(
            onPressed: _pickLogo,
            icon: const Icon(Icons.upload, size: 18),
            label: const Text('Choose another image'),
          ),
        },
        const SizedBox(height: 24),
        Text('Size', style: text.titleSmall),
        Slider(
          value: _design.scale,
          min: 0.3,
          max: 1,
          semanticFormatterCallback: (v) => '${(v * 100).round()} percent',
          onChanged: (v) => _change(_design.copyWith(scale: v), save: false),
          onChangeEnd: (v) => _change(_design.copyWith(scale: v)),
        ),
        if (_design.scale > 0.67)
          Text(
            'Android may crop the corners of anything this large.',
            style: text.bodySmall,
          ),
        const SizedBox(height: 20),
        ColorField(
          label: 'Background',
          value: _design.background,
          onChanged: (c) => _change(_design.copyWith(background: c)),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Fade to a second colour'),
          value: _design.backgroundEnd != null,
          onChanged: (on) => _change(
            _design.copyWith(backgroundEnd: () => on ? 0xFF12302B : null),
          ),
        ),
        if (_design.backgroundEnd case final end?)
          ColorField(
            label: 'Bottom colour',
            value: end,
            onChanged: (c) => _change(_design.copyWith(backgroundEnd: () => c)),
          ),
        if (_design.kind != GlyphKind.image) ...[
          const SizedBox(height: 20),
          ColorField(
            label: 'Symbol or letters',
            value: _design.foreground,
            onChanged: (c) => _change(_design.copyWith(foreground: c)),
          ),
        ],
      ],
    );
  }
}
