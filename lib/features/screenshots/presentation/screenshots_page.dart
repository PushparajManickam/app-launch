import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/browser/browser.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/check_tile.dart';
import '../../../core/widgets/confirm.dart';
import '../../../core/widgets/section.dart';
import '../../../core/widgets/selectable.dart';
import '../../checklist/domain/listing_items.dart';
import '../../project/domain/project.dart';
import '../../project/domain/screenshots.dart';
import '../../project/presentation/background_picker.dart';
import '../../project/presentation/project_cubit.dart';
import '../../project/presentation/save_project.dart';
import '../../project/presentation/workspace_page.dart';
import '../data/capture_files.dart';
import '../data/screenshot_export.dart';
import '../domain/screenshot_rules.dart';
import 'screenshot_art.dart';
import 'screenshot_preview.dart';

class ScreenshotsPage extends StatefulWidget {
  const ScreenshotsPage({super.key, this.openSize});

  /// The name of the size to start with, from the address.
  final String? openSize;

  @override
  State<ScreenshotsPage> createState() => _ScreenshotsPageState();
}

class _ScreenshotsPageState extends State<ScreenshotsPage> {
  late ScreenshotSize? _picked = ScreenshotSize.values
      .asNameMap()[widget.openSize];
  int _selected = 0;

  /// What the export is doing, or null.
  String? _progress;

  /// Captures are being read and stored.
  bool _adding = false;
  String? _problem;

  /// Keys of the captures that this browser no longer has.
  final _lost = <String>{};

  bool get _busy => _adding || _progress != null;

  static List<ScreenshotSize> _sizes(Project project) => [
    for (final size in ScreenshotSize.values)
      if (project.stores.contains(size.store)) size,
  ];

  ScreenshotSize _size(Project project, Store store) {
    final sizes = _sizes(project);
    return sizes.contains(_picked)
        ? _picked!
        : sizes.firstWhere((size) => size.store == store);
  }

  @override
  Widget build(BuildContext context) => WorkspacePage(
    route: Routes.screenshots,
    title: (_, _) => 'Screenshot studio',
    summary: (project, store) {
      final size = _size(project, store);
      return _progress ??
          switch (project.screenshots.exportedAt(size)) {
            0 => 'Not exported yet',
            1 => 'Exported 1 file at ${size.sizeText}',
            final count => 'Exported $count files at ${size.sizeText}',
          };
    },
    action: (project, store) {
      final size = _size(project, store);
      final count = project.screenshots.readyAt(size).length;
      return FilledButton(
        onPressed: _busy || count == 0
            ? null
            : () => unawaited(_export(project, size)),
        style: context.exportButton,
        child: Text(
          _progress != null
              ? 'Exporting'
              : switch (count) {
                  0 => 'Export screenshots',
                  1 => 'Export 1 screenshot',
                  _ => 'Export $count screenshots',
                },
        ),
      );
    },
    content: (project, store) {
      final size = _size(project, store);
      final set = project.screenshots;
      final at = math.min(_selected, set.shots.length - 1);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 28,
        children: [
          _sizeControls(project, size),
          _strip(set, size, at),
          _shotControls(set, size, at),
        ],
      );
    },
  );

  Widget _sizeControls(Project project, ScreenshotSize size) {
    final set = project.screenshots;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Section(
          label: 'Screenshot size',
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final other in _sizes(project))
                _sizeButton(other, other == size),
            ],
          ),
        ),
        Text(
          size.advice,
          style: context.text.bodyMedium!.copyWith(color: context.tokens.muted),
        ),
        if (size == ScreenshotSize.ipad)
          CheckTile(
            title: 'My app is for iPhone only',
            subtitle:
                'A new Flutter app also runs on iPad. To leave iPad out, '
                'remove it from Supported Destinations in Xcode.',
            value: set.iphoneOnly,
            onChanged: () =>
                _edit((now) => now.copyWith(iphoneOnly: !now.iphoneOnly)),
          ),
      ],
    );
  }

  Widget _sizeButton(ScreenshotSize size, bool selected) {
    final t = context.tokens;
    return Selectable(
      selected: selected,
      child: TextButton(
        onPressed: () => setState(() {
          _picked = size;
          _problem = null;
        }),
        style: t
            .plainLink(
              context.text.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
              t.ink,
            )
            .copyWith(
              minimumSize: const WidgetStatePropertyAll(Size(44, 60)),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(vertical: 8, horizontal: 20),
              ),
              backgroundColor: WidgetStatePropertyAll(
                selected ? t.lavenderPale : t.surface,
              ),
              side: WidgetStatePropertyAll(
                BorderSide(color: selected ? t.violet : t.lavender, width: 2),
              ),
            ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(size.label),
            Text(
              size.sizeText,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w400,
                color: t.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _strip(ScreenshotSet set, ScreenshotSize size, int at) {
    final t = context.tokens;
    final gap = context.fluid(0.02, 10, 28);
    return Container(
      padding: EdgeInsets.all(context.fluid(0.026, 16, 36)),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: t.lavender,
        borderRadius: BorderRadius.circular(t.panelRadius),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: switch (size) {
            ScreenshotSize.playPhone => 760,
            ScreenshotSize.iphone => 640,
            ScreenshotSize.ipad => 960,
          },
        ),
        child: LayoutBuilder(
          builder: (context, box) => Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final (i, shot) in set.shots.indexed)
                SizedBox(
                  // Rounded down so that the third one never wraps.
                  width: ((box.maxWidth - 2 * gap) / 3).floorToDouble(),
                  child: _frame(size, shot, i, selected: i == at),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _frame(
    ScreenshotSize size,
    Screenshot shot,
    int i, {
    required bool selected,
  }) {
    final key = shot.captures[size];
    final caption = shot.caption.trim();
    return Selectable(
      selected: selected,
      label: [
        'Edit screenshot ${i + 1}: ${caption.isEmpty ? 'no caption' : caption}',
        if (key == null)
          'No capture yet'
        else if (_lost.contains(key))
          'Its capture is missing',
      ].join('. '),
      child: TextButton(
        onPressed: () => setState(() {
          _selected = i;
          _problem = null;
        }),
        style: ButtonStyle(
          shape: context.tokens.controlShape(radius: 18, picked: selected),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: size.aspectRatio,
            child: ScreenshotPreview(
              size: size,
              shot: shot,
              onLost: (key) => setState(() => _lost.add(key)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _shotControls(ScreenshotSet set, ScreenshotSize size, int at) {
    final shot = set.shots[at];
    return TwoColumns(
      stackBelow: 628,
      gap: 48,
      stackedGap: 28,
      first: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 28,
        children: [
          _captureControls(set, size, at),
          _CaptionField(
            // Starts again with the text of another screenshot.
            key: ValueKey((at, set.shots.length)),
            number: at + 1,
            caption: shot.caption,
            onChanged: (caption) =>
                _editShot(at, (shot) => shot.copyWith(caption: caption)),
          ),
        ],
      ),
      second: BackgroundPicker(
        selected: shot.background,
        colourOf: (backdrop) => screenshotColours(context.tokens, backdrop).$1,
        onPicked: (backdrop) =>
            _editShot(at, (shot) => shot.copyWith(background: backdrop)),
      ),
    );
  }

  Widget _captureControls(ScreenshotSet set, ScreenshotSize size, int at) {
    final t = context.tokens;
    final shot = set.shots[at];
    final key = shot.captures[size];
    final room = size.most - set.readyAt(size).length;
    final problem =
        _problem ??
        (_lost.contains(key)
            ? 'This capture is no longer in this browser. Upload it again.'
            : null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          'Capture for screenshot ${at + 1}',
          style: context.text.titleMedium,
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            problem ??
                (key != null
                    ? 'Using your capture.'
                    : room == 0
                    ? '${size.store.label} takes ${size.most} screenshots at '
                          'most, and you have them all.'
                    : 'No capture yet. You can choose several PNG or JPEG '
                          'files at once. Before you take them, set '
                          'debugShowCheckedModeBanner to false in your app to '
                          'hide the debug ribbon.'),
            style: context.text.bodyMedium!.copyWith(
              color: problem == null ? t.muted : t.warnText,
            ),
          ),
        ),
        Wrap(
          spacing: 20,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton(
              onPressed: _busy || (key == null && room == 0)
                  ? null
                  : () => unawaited(_upload(size, at, old: key, room: room)),
              style: context.smallButton,
              child: Text(key == null ? 'Upload captures' : 'Replace capture'),
            ),
            if (set.shots.length < size.most)
              TextButton(
                onPressed: _busy
                    ? null
                    : () {
                        setState(() {
                          _selected = set.shots.length;
                          _problem = null;
                        });
                        _edit((now) => now.withNewShot());
                      },
                child: const Text('Add screenshot'),
              ),
            if (set.shots.length > 1)
              TextButton(
                onPressed: _busy ? null : () => unawaited(_remove(shot, at)),
                child: const Text('Remove screenshot'),
              ),
          ],
        ),
      ],
    );
  }

  Future<bool> _save(ScreenshotSet Function(ScreenshotSet now) change) =>
      context.updateProject(
        (now) => now.copyWith(screenshots: change(now.screenshots)),
      );

  void _edit(ScreenshotSet Function(ScreenshotSet now) change) =>
      unawaited(_save(change));

  void _editShot(int at, Screenshot Function(Screenshot shot) change) =>
      _edit((now) => now.withShot(at, change(now.shots[at])));

  /// Fills the screenshot [at] and, if it was empty, others after it.
  Future<void> _upload(
    ScreenshotSize size,
    int at, {
    required String? old,
    required int room,
  }) async {
    const types = 'image/png,image/jpeg';
    final browser = context.read<Browser>();
    final files = old == null
        ? await browser.pickFiles(types)
        : [?await browser.pickFile(types)];
    if (files.isEmpty || !mounted) return;
    setState(() => _adding = true);
    final (:keys, :problem) = await storeCaptures(
      browser,
      files,
      size: size,
      room: old == null ? room : 1,
    );
    if (!mounted) return _forget(browser, keys);
    final saved =
        keys.isEmpty ||
        await _save((now) => now.withCaptures(size, keys, at: at));
    if (mounted) {
      setState(() {
        _adding = false;
        _problem = problem;
      });
    }
    // The project never points to a picture that is already gone.
    await _forget(browser, saved ? [if (keys.isNotEmpty) ?old] : keys);
  }

  Future<void> _remove(Screenshot shot, int at) async {
    final browser = context.read<Browser>();
    final sure =
        (shot.caption.isEmpty && shot.captures.isEmpty) ||
        await confirm(
          context,
          title: 'Remove screenshot ${at + 1}?',
          message:
              'This deletes its caption and its captures for every size. '
              'You cannot undo it.',
          keep: 'Keep screenshot',
          goAhead: 'Remove screenshot',
        );
    if (!sure || !mounted) return;
    if (!await _save((now) => now.withoutShot(at))) return;
    if (mounted) setState(() => _problem = null);
    await _forget(browser, shot.captures.values);
  }

  /// Deletes pictures that no screenshot uses. One that stays behind is only
  /// wasted space, and goes with the project.
  static Future<void> _forget(Browser browser, Iterable<String> keys) async {
    for (final key in keys) {
      await browser.deleteImage(key).catchError((Object _) {});
    }
  }

  /// Goes on if the user opens another screen meanwhile.
  Future<void> _export(Project project, ScreenshotSize size) async {
    final cubit = context.read<ProjectCubit>();
    final browser = context.read<Browser>();
    final messenger = ScaffoldMessenger.of(context);
    final set = project.screenshots;
    final count = set.readyAt(size).length;
    setState(() {
      _progress = 'Drawing 1 of $count';
      _problem = null;
    });
    String? problem;
    try {
      final zip = await exportScreenshots(
        context.tokens,
        size,
        set,
        browser,
        onProgress: (file) {
          if (mounted) setState(() => _progress = 'Drawing $file of $count');
        },
      );
      final (:width, :height) = size.pixels;
      browser.download(
        '${project.packageId.split('.').last}-screenshots-'
        '${width}x$height.zip',
        zip,
      );
      if (cubit.state case final now?) {
        await saveOrTell(
          cubit,
          messenger,
          now.copyWith(
            screenshots: now.screenshots.markExported(size, set.designAt(size)),
          ),
        );
      }
    } on LostCapture catch (lost) {
      problem =
          'The capture of screenshot ${lost.number} is no longer in this '
          'browser. Upload it again, then export.';
    } on Object {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('The screenshots could not be exported. Try again.'),
        ),
      );
    }
    if (mounted) {
      setState(() {
        _progress = null;
        _problem = problem;
      });
    } else if (problem != null) {
      messenger.showSnackBar(SnackBar(content: Text(problem)));
    }
  }
}

/// Counts the characters and saves the caption while the user types.
class _CaptionField extends StatefulWidget {
  const _CaptionField({
    super.key,
    required this.number,
    required this.caption,
    required this.onChanged,
  });

  final int number;
  final String caption;
  final ValueChanged<String> onChanged;

  @override
  State<_CaptionField> createState() => _CaptionFieldState();
}

class _CaptionFieldState extends State<_CaptionField> {
  late final _text = TextEditingController(text: widget.caption);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = 'Caption for screenshot ${widget.number}';
    final style = context.text.titleMedium!;
    final count = '${characterCount(_text.text)} of $maxCaption';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(
              child: ExcludeSemantics(child: Text(label, style: style)),
            ),
            Text(
              count,
              semanticsLabel: '$count characters',
              style: style.copyWith(
                fontWeight: FontWeight.w500,
                color: context.tokens.muted,
              ),
            ),
          ],
        ),
        Semantics(
          label: label,
          child: TextField(
            controller: _text,
            onChanged: (text) {
              setState(() {});
              widget.onChanged(text);
            },
            minLines: 2,
            maxLines: null,
            inputFormatters: [
              FilteringTextInputFormatter.singleLineFormatter,
              LengthLimitingTextInputFormatter(maxCaption),
            ],
            style: context.text.bodyLarge!.copyWith(fontSize: 18),
            decoration: const InputDecoration(
              contentPadding: EdgeInsets.symmetric(
                vertical: 14,
                horizontal: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
