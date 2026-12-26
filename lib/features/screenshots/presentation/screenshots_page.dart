import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/browser/browser.dart';
import '../../../core/colours.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/check_tile.dart';
import '../../../core/widgets/confirm.dart';
import '../../../core/widgets/heading.dart';
import '../../../core/widgets/labelled_slider.dart';
import '../../../core/widgets/section.dart';
import '../../../core/widgets/segments.dart';
import '../../../core/widgets/selectable.dart';
import '../../checklist/domain/listing_items.dart';
import '../../logo/presentation/logo_art.dart';
import '../../logo/presentation/symbol_cubit.dart';
import '../../project/domain/backdrop.dart';
import '../../project/domain/project.dart';
import '../../project/domain/screenshots.dart';
import '../../project/domain/shot_layout.dart';
import '../../project/presentation/colour_picker.dart';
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
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 28,
        children: [
          _sizeControls(project, size),
          _strip(project.screenshots, size, _at(project)),
        ],
      );
    },
    reminder: (project, store) => _smallPreview(
      project.screenshots.shots[_at(project)],
      _size(project, store),
    ),
    below: (project, store) {
      final at = _at(project);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 28,
        children: [
          _shotControls(project, _size(project, store), at),
          _layoutControls(project.screenshots, at),
        ],
      );
    },
  );

  /// The screenshot that the controls change.
  int _at(Project project) =>
      math.min(_selected, project.screenshots.shots.length - 1);

  /// Screen readers skip it, because it repeats one of the strip.
  Widget _smallPreview(Screenshot shot, ScreenshotSize size) {
    final window = MediaQuery.sizeOf(context).height;
    // Less while the keyboard of a phone is open.
    final free = window - MediaQuery.viewInsetsOf(context).bottom;
    return ExcludeSemantics(
      child: Container(
        color: context.tokens.lavender,
        padding: const EdgeInsets.all(12),
        alignment: Alignment.center,
        height: (free * 0.32).clamp(96, 320),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: size.aspectRatio,
            child: ScreenshotPreview(size: size, shot: shot),
          ),
        ),
      ),
    );
  }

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
    final caption = [
      shot.title.trim(),
      shot.caption.trim(),
    ].where((text) => text.isNotEmpty).join(', ');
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

  Widget _shotControls(Project project, ScreenshotSize size, int at) {
    final set = project.screenshots;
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
          _TextField(
            // Starts again with the text of another screenshot.
            key: ValueKey(('title', at, set.shots.length)),
            label: 'Title for screenshot ${at + 1}',
            help:
                'Optional. With a title, the caption becomes the smaller '
                'line below it.',
            text: shot.title,
            most: maxTitle,
            onChanged: (title) =>
                _editShot(at, (shot) => shot.copyWith(title: title)),
          ),
          _TextField(
            key: ValueKey(('caption', at, set.shots.length)),
            label: 'Caption for screenshot ${at + 1}',
            text: shot.caption,
            most: maxCaption,
            onChanged: (caption) =>
                _editShot(at, (shot) => shot.copyWith(caption: caption)),
          ),
        ],
      ),
      second: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 28,
        children: _colours(project, at),
      ),
    );
  }

  List<Widget> _colours(Project project, int at) {
    final t = context.tokens;
    final shot = project.screenshots.shots[at];
    final (background, text) = coloursOfShot(t, shot);
    final brand = brandColours(
      t,
      project,
      context.watch<SymbolCubit>().state[project.id],
    );
    return [
      ColourPicker(
        label: 'Background',
        presets: {
          for (final backdrop in Backdrop.values)
            backdrop: (backdrop.label, screenshotColours(t, backdrop).$1),
        },
        preset: shot.ownBackground == null ? shot.background : null,
        colour: background,
        suggestions: screenshotBackgrounds(brand),
        suggestionsLabel: project.logo.hasSymbol
            ? 'Suggested from your logo'
            : 'Suggested from your icon',
        contrastWith: 'the text',
        contrast: (colour) => contrastOf(
          colour,
          colour == background
              ? text
              : coloursOfShot(
                  t,
                  shot.withBackground(
                    shot.background,
                    own: colour,
                    shade: colour,
                  ),
                ).$2,
        ),
        onPreset: (backdrop) => _editShot(
          at,
          (shot) => shot.withBackground(
            backdrop,
            shade: screenshotColours(t, backdrop).$1,
          ),
        ),
        onPicked: (colour) => _editShot(
          at,
          (shot) =>
              shot.withBackground(shot.background, own: colour, shade: colour),
        ),
      ),
      ColourPicker(
        label: 'Text color',
        colour: text,
        suggestions: textColours(background, brand),
        suggestionsLabel: 'Suggested, with a strong contrast',
        contrastWith: 'the background',
        contrast: (colour) => contrastOf(colour, background),
        onPicked: (colour) => _editShot(at, (shot) => shot.withText(colour)),
        onReset: shot.ownText == null
            ? null
            : () => _editShot(at, (shot) => shot.withText(null)),
      ),
    ];
  }

  Widget _layoutControls(ScreenshotSet set, int at) {
    final t = context.tokens;
    final shot = set.shots[at];
    final layout = shot.layout;
    void change(ShotLayout Function(ShotLayout layout) edit) =>
        _editShot(at, (shot) => shot.copyWith(layout: edit(shot.layout)));

    Widget choice<T>(
      String label,
      Map<T, String> labels,
      T selected,
      ValueChanged<T> onPicked,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        ExcludeSemantics(child: Text(label, style: context.text.titleMedium)),
        Section(
          label: label,
          child: Segments(
            labels: labels,
            selected: selected,
            onPicked: onPicked,
          ),
        ),
      ],
    );

    List<Widget> shift(String part, Shift now, ValueChanged<Shift> onMoved) => [
      LabelledSlider(
        label: '$part, left or right',
        value: now.x,
        min: -maxShift,
        max: maxShift,
        onChanged: (x) => onMoved((x: x, y: now.y)),
      ),
      LabelledSlider(
        label: '$part, up or down',
        value: now.y,
        min: -maxShift,
        max: maxShift,
        onChanged: (y) => onMoved((x: now.x, y: y)),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        Heading(
          'Layout of screenshot ${at + 1}',
          level: 2,
          style: t.heading(26),
        ),
        TwoColumns(
          stackBelow: 628,
          gap: 48,
          stackedGap: 20,
          shares: (1, 1),
          first: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 20,
            children: [
              choice(
                'Text position',
                {for (final place in TextPlace.values) place: place.label},
                layout.place,
                (place) => change((now) => now.copyWith(place: place)),
              ),
              choice(
                'Text alignment',
                {for (final side in TextSide.values) side: side.label},
                layout.side,
                (side) => change((now) => now.copyWith(side: side)),
              ),
              if (shot.title.trim().isNotEmpty)
                ...shift(
                  'Title',
                  layout.title,
                  (to) => change((now) => now.copyWith(title: to)),
                ),
              if (shot.caption.trim().isNotEmpty)
                ...shift(
                  'Caption',
                  layout.caption,
                  (to) => change((now) => now.copyWith(caption: to)),
                ),
              Text(
                shot.title.trim().isEmpty && shot.caption.trim().isEmpty
                    ? 'Type a title or a caption to move it.'
                    : 'Text stops at the margins, so it is never cut off.',
                style: context.text.bodyMedium!.copyWith(color: t.muted),
              ),
            ],
          ),
          second: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 20,
            children: [
              LabelledSlider(
                label: 'Device size',
                value: layout.deviceSize,
                min: minDeviceSize,
                max: maxDeviceSize,
                onChanged: (size) =>
                    change((now) => now.copyWith(deviceSize: size)),
              ),
              ...shift(
                'Device',
                layout.device,
                (to) => change((now) => now.copyWith(device: to)),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 20,
          runSpacing: 8,
          children: [
            if (set.shots.length > 1)
              TextButton(
                onPressed: () => _edit((now) => now.withStyleOf(at)),
                child: const Text('Use these colors and layout for all'),
              ),
            if (layout != const ShotLayout())
              TextButton(
                onPressed: () => change((_) => const ShotLayout()),
                child: const Text('Reset layout'),
              ),
          ],
        ),
      ],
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
        shot.isEmpty ||
        await confirm(
          context,
          title: 'Remove screenshot ${at + 1}?',
          message:
              'This deletes its texts and its captures for every size. '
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
      // Another project may be open by now.
      if (cubit.byId(project.id) case final now?) {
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

/// Counts the characters and saves the text while the user types.
class _TextField extends StatefulWidget {
  const _TextField({
    super.key,
    required this.label,
    this.help,
    required this.text,
    required this.most,
    required this.onChanged,
  });

  final String label;
  final String? help;
  final String text;
  final int most;
  final ValueChanged<String> onChanged;

  @override
  State<_TextField> createState() => _TextFieldState();
}

class _TextFieldState extends State<_TextField> {
  late final _text = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    final style = context.text.titleMedium!;
    final count = '${characterCount(_text.text)} of ${widget.most}';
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
              LengthLimitingTextInputFormatter(widget.most),
            ],
            style: context.text.bodyLarge!.copyWith(fontSize: 18),
            decoration: InputDecoration(
              helperText: widget.help,
              contentPadding: const EdgeInsets.symmetric(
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
