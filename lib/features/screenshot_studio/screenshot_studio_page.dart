import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/store_specs.dart';
import '../../core/services/file_service.dart';
import '../../core/services/raster.dart';
import '../../core/utils/validators.dart';
import '../../shared/models/app_project.dart';
import '../../shared/widgets/common.dart';
import 'screenshot_painter.dart';

class Shot {
  const Shot({this.image, this.caption = ''});
  final ui.Image? image;
  final String caption;
}

class StudioState {
  const StudioState({
    this.shots = const [],
    this.selected = 0,
    this.style = const ShotStyle(),
  });
  final List<Shot> shots;
  final int selected;
  final ShotStyle style;

  StudioState copyWith({List<Shot>? shots, int? selected, ShotStyle? style}) =>
      StudioState(
        shots: shots ?? this.shots,
        selected: selected ?? this.selected,
        style: style ?? this.style,
      );
}

/// Lives until the tab closes, so moving between pages keeps the work.
/// shortcut: images are not persisted because localStorage holds about 5 MB,
/// move them to IndexedDB when people ask to resume later.
final studioProvider =
    NotifierProvider.family<StudioNotifier, StudioState, String>(
      (projectId) => StudioNotifier(),
    );

class StudioNotifier extends Notifier<StudioState> {
  @override
  StudioState build() => const StudioState();

  void addAll(List<Shot> shots) {
    final all = [...state.shots, ...shots];
    state = state.copyWith(shots: all, selected: all.length - shots.length);
  }

  void select(int index) => state = state.copyWith(selected: index);
  void restyle(ShotStyle style) => state = state.copyWith(style: style);

  void setCaption(String caption) => state = state.copyWith(
    shots: [
      for (final (i, s) in state.shots.indexed)
        i == state.selected ? Shot(image: s.image, caption: caption) : s,
    ],
  );

  void removeSelected() {
    final shots = [...state.shots]..removeAt(state.selected);
    state = state.copyWith(
      shots: shots,
      selected: shots.isEmpty ? 0 : state.selected.clamp(0, shots.length - 1),
    );
  }
}

class ScreenshotStudioPage extends ConsumerStatefulWidget {
  const ScreenshotStudioPage({super.key, required this.project});
  final AppProject project;

  @override
  ConsumerState<ScreenshotStudioPage> createState() =>
      _ScreenshotStudioPageState();
}

class _ScreenshotStudioPageState extends ConsumerState<ScreenshotStudioPage> {
  late final _sizes = [
    for (final s in storeSizes)
      if (widget.project.targets(
        s.id.startsWith('play') ? AppPlatform.android : AppPlatform.ios,
      ))
        s,
  ];
  late var _previewSize = _sizes.first;
  late final _export = {_sizes.first.id};
  String? _progress;

  StudioNotifier get _notifier =>
      ref.read(studioProvider(widget.project.id).notifier);
  String? get _font => Theme.of(context).textTheme.headlineLarge?.fontFamily;

  Future<void> _addScreenshots() async {
    final files = await ref.read(fileServiceProvider).pickImages();
    final shots = <Shot>[];
    final unreadable = <String>[];
    for (final f in files) {
      try {
        shots.add(
          Shot(
            image: await decodeImage(f.bytes),
            caption: 'Say what this screen does',
          ),
        );
      } catch (_) {
        unreadable.add(f.name);
      }
    }
    if (!mounted) return;
    if (shots.isNotEmpty) _notifier.addAll(shots);
    if (unreadable.isNotEmpty) {
      showMessage(
        context,
        'Could not read ${unreadable.join(', ')}. Use PNG, JPEG or WebP.',
      );
    }
  }

  Future<void> _download() async {
    final studio = ref.read(studioProvider(widget.project.id));
    final sizes = _sizes.where((s) => _export.contains(s.id)).toList();
    final font = _font;
    final total = sizes.length * studio.shots.length;
    final files = <String, List<int>>{};
    try {
      await GoogleFonts.pendingFonts();
      for (final size in sizes) {
        for (final (i, shot) in studio.shots.indexed) {
          setState(() => _progress = 'Image ${files.length + 1} of $total');
          // Lets the browser paint the progress text before the heavy work.
          await Future<void>.delayed(const Duration(milliseconds: 30));
          files['${size.id}/${(i + 1).toString().padLeft(2, '0')}.png'] =
              await renderPng(
                size.width,
                size.height,
                (canvas, area) => paintShot(
                  canvas,
                  area,
                  studio.style,
                  shot.caption,
                  shot.image,
                  font,
                ),
                opaque: true,
              );
          if (!mounted) return;
        }
      }
      await ref
          .read(fileServiceProvider)
          .saveZip('${slug(widget.project.name)}-screenshots.zip', files);
      if (mounted) showMessage(context, 'Downloaded $total images');
    } catch (e) {
      if (mounted) showMessage(context, 'The images were not exported: $e');
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final studio = ref.watch(studioProvider(widget.project.id));
    final empty = studio.shots.isEmpty;
    return PageBody(
      title: 'Screenshot studio',
      intro:
          'Turn plain screenshots into store images at the exact pixel '
          'sizes. Your pictures stay in this browser tab and are cleared when '
          'you close it.',
      actions: [
        if (empty)
          FilledButton.icon(
            onPressed: _addScreenshots,
            icon: const Icon(Icons.add_photo_alternate_outlined, size: 20),
            label: const Text('Add screenshots'),
          ),
        OutlinedButton.icon(
          onPressed: () =>
              _notifier.addAll([Shot(caption: widget.project.name)]),
          icon: const Icon(Icons.title, size: 20),
          label: const Text('Add a text-only image'),
        ),
        if (!empty) ...[
          OutlinedButton.icon(
            onPressed: _addScreenshots,
            icon: const Icon(Icons.add_photo_alternate_outlined, size: 20),
            label: const Text('Add screenshots'),
          ),
          FilledButton.icon(
            onPressed: _progress != null || _export.isEmpty ? null : _download,
            icon: const Icon(Icons.download, size: 20),
            label: Text(_progress ?? 'Download images'),
          ),
        ],
      ],
      children: [
        if (empty)
          Panel(
            child: Text(
              'Take screenshots on a phone or emulator, then add them here. '
              'Text-only images work well for the Google Play feature graphic.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          )
        else ...[
          _filmstrip(context, studio),
          const SizedBox(height: 24),
          TwoPane(
            first: _preview(context, studio),
            second: _controls(context, studio),
          ),
        ],
      ],
    );
  }

  Widget _filmstrip(BuildContext context, StudioState studio) => SizedBox(
    height: 116,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: studio.shots.length,
      separatorBuilder: (_, _) => const SizedBox(width: 10),
      itemBuilder: (context, i) => Semantics(
        button: true,
        selected: i == studio.selected,
        label: 'Image ${i + 1}',
        child: InkWell(
          onTap: () => _notifier.select(i),
          child: Container(
            width: 66,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              border: Border.all(
                width: 2,
                color: i == studio.selected
                    ? Theme.of(context).colorScheme.primary
                    : Colors.transparent,
              ),
            ),
            child: CustomPaint(
              painter: _ShotPainter(studio.style, studio.shots[i], _font),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _preview(BuildContext context, StudioState studio) => Panel(
    child: Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 520),
          child: AspectRatio(
            aspectRatio: _previewSize.width / _previewSize.height,
            child: CustomPaint(
              painter: _ShotPainter(
                studio.style,
                studio.shots[studio.selected],
                _font,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        DropdownButton<StoreSize>(
          isExpanded: true,
          value: _previewSize,
          items: [
            for (final s in _sizes)
              DropdownMenuItem(
                value: s,
                child: Text('${s.label}, ${s.dimensions}'),
              ),
          ],
          onChanged: (s) => setState(() => _previewSize = s!),
        ),
      ],
    ),
  );

  Widget _controls(BuildContext context, StudioState studio) {
    final text = Theme.of(context).textTheme;
    final style = studio.style;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          key: ValueKey('${studio.selected}/${studio.shots.length}'),
          initialValue: studio.shots[studio.selected].caption,
          decoration: const InputDecoration(
            labelText: 'Caption',
            helperText: 'Name one benefit in a few words.',
          ),
          maxLines: 2,
          minLines: 1,
          onChanged: _notifier.setCaption,
        ),
        const SizedBox(height: 20),
        Text('Layout', style: text.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final layout in ShotLayout.values)
              ChoiceChip(
                label: Text(layout.label),
                selected: style.layout == layout,
                onSelected: (_) =>
                    _notifier.restyle(style.copyWith(layout: layout)),
              ),
          ],
        ),
        const SizedBox(height: 20),
        ColorField(
          label: 'Background',
          value: style.background,
          onChanged: (c) => _notifier.restyle(style.copyWith(background: c)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Dark device frame'),
          value: style.frame,
          onChanged: (v) => _notifier.restyle(style.copyWith(frame: v)),
        ),
        const SizedBox(height: 12),
        Text('Sizes to download', style: text.titleSmall),
        for (final s in _sizes)
          CheckboxListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(s.label, style: text.bodyMedium),
            subtitle: Text(s.dimensions),
            value: _export.contains(s.id),
            onChanged: (on) =>
                setState(() => on! ? _export.add(s.id) : _export.remove(s.id)),
          ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: _notifier.removeSelected,
          icon: const Icon(Icons.delete_outline, size: 18),
          label: const Text('Remove this image'),
        ),
      ],
    );
  }
}

class _ShotPainter extends CustomPainter {
  _ShotPainter(this.style, this.shot, this.font);
  final ShotStyle style;
  final Shot shot;
  final String? font;

  @override
  void paint(Canvas canvas, Size size) =>
      paintShot(canvas, size, style, shot.caption, shot.image, font);

  @override
  bool shouldRepaint(_ShotPainter old) =>
      old.style != style || old.shot != shot || old.font != font;
}
