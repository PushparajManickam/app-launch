import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/browser/browser.dart';
import '../../../core/colours.dart';
import '../../../core/images/images.dart';
import '../../../core/router/app_router.dart';
import '../../../core/store_limits.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/check_tile.dart';
import '../../../core/widgets/four_cells.dart';
import '../../../core/widgets/heading.dart';
import '../../../core/widgets/kolam.dart';
import '../../../core/widgets/labelled_slider.dart';
import '../../../core/widgets/section.dart';
import '../../../core/widgets/selectable.dart';
import '../../project/domain/backdrop.dart';
import '../../project/domain/image_facts.dart';
import '../../project/domain/logo.dart';
import '../../project/domain/project.dart';
import '../../project/presentation/colour_picker.dart';
import '../../project/presentation/project_cubit.dart';
import '../../project/presentation/save_project.dart';
import '../../project/presentation/workspace_page.dart';
import '../../validator/data/image_inspector.dart';
import '../data/icon_export.dart';
import '../domain/safe_zone.dart';
import 'app_icon.dart';
import 'logo_art.dart';
import 'symbol_cubit.dart';

/// Launcher shapes. The corner is a share of the icon's width.
const _crops = [
  ('Circle', 0.5),
  ('Squircle', 0.36),
  ('Rounded', 0.17),
  ('iOS', 0.23),
];

const _files = [
  ('Google Play icon', '512 px'),
  ('App Store icon, no transparency', '1024 px'),
  ('Android foreground', '${AdaptiveIcon.pixels} px'),
  ('Android background', '${AdaptiveIcon.pixels} px'),
  ('Android themed icon, one color', '${AdaptiveIcon.pixels} px'),
];

class LogoPage extends StatefulWidget {
  const LogoPage({super.key});

  @override
  State<LogoPage> createState() => _LogoPageState();
}

class _LogoPageState extends State<LogoPage> {
  int _crop = 1;
  bool _guides = true;
  bool _busy = false;
  String? _problem;

  /// The symbol that [_safeSize] belongs to.
  Object? _measured;
  int? _safeSize;

  @override
  Widget build(BuildContext context) {
    final id = context.select((ProjectCubit c) => c.state?.id);
    final picture = context.watch<SymbolCubit>().state[id];
    final symbol = picture?.image;
    return WorkspacePage(
      route: Routes.logo,
      title: (_, _) => 'Logo studio',
      summary: (project, _) =>
          project.iconsExported ? 'Exported 5 files' : 'Not exported yet',
      action: (project, _) => FilledButton(
        onPressed: _busy || (project.logo.hasSymbol && symbol == null)
            ? null
            : () => unawaited(
                _export(project, LogoArt(context.tokens, project, symbol)),
              ),
        style: context.exportButton,
        child: Text(_busy ? 'Exporting' : 'Export icon set'),
      ),
      content: (project, _) {
        final art = LogoArt(context.tokens, project, symbol);
        _measure(art);
        return TwoColumns(
          stackBelow: 660,
          gap: 40,
          stackedGap: 32,
          first: _preview(art),
          second: _controls(project, art, picture),
        );
      },
    );
  }

  /// Finds the safe size again when the symbol itself changes.
  void _measure(LogoArt art) {
    final symbol = art.image ?? art.initials;
    if (symbol == _measured) return;
    _measured = symbol;
    _safeSize = null;
    unawaited(
      art.measureReach().then((reach) {
        if (!mounted || symbol != _measured || reach == 0) return;
        setState(() => _safeSize = largestSafeSize(reach));
      }),
    );
  }

  Widget _preview(LogoArt art) {
    final t = context.tokens;
    final safe = _safeSize;
    final over = safe != null && art.size > safe;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        Container(
          padding: EdgeInsets.all(context.fluid(0.026, 16, 36)),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: t.lavender,
            borderRadius: BorderRadius.circular(t.panelRadius),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: AspectRatio(
              aspectRatio: 1,
              child: Semantics(
                label: 'Icon preview',
                image: true,
                child: CustomPaint(
                  painter: _PreviewPainter(art, _crops[_crop].$2, _guides),
                ),
              ),
            ),
          ),
        ),
        if (safe != null)
          Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
              decoration: BoxDecoration(
                color: over ? t.warnBg : t.lavenderTint,
                borderRadius: BorderRadius.circular(t.controlRadius),
              ),
              child: Text(
                over
                    ? 'The symbol leaves the safe zone, so some launchers will '
                          'crop it. Bring it to $safe% or less.'
                    : 'The symbol sits inside the safe zone on every launcher.',
                style: context.text.bodyMedium!.copyWith(
                  fontWeight: FontWeight.w500,
                  color: over ? t.warnText : t.violetDark,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _controls(Project project, LogoArt art, LogoPicture? picture) {
    final t = context.tokens;
    final logo = project.logo;
    final label = context.text.titleMedium;
    final problem =
        _problem ??
        (logo.hasSymbol && art.image == null
            ? 'Your picture is no longer in this browser. Upload it again, or '
                  'use the initials.'
            : null);
    void save(Logo logo) =>
        unawaited(context.saveProject(project.copyWith(logo: logo)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 30,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text('Symbol', style: label),
            Semantics(
              liveRegion: true,
              child: Text(
                problem ??
                    (logo.hasSymbol
                        ? 'Using your picture.'
                        : 'Using the initials ${art.initials}. You can upload '
                              'a PNG with a transparent background instead.'),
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
                  onPressed: _busy ? null : () => unawaited(_upload(project)),
                  style: context.smallButton,
                  child: Text(logo.hasSymbol ? 'Replace PNG' : 'Upload a PNG'),
                ),
                if (logo.hasSymbol)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => unawaited(_useInitials(project)),
                    child: const Text('Use initials'),
                  ),
              ],
            ),
          ],
        ),
        ..._colours(project, picture, save),
        LabelledSlider(
          label: 'Symbol size',
          value: logo.size,
          min: minSymbolSize,
          max: maxSymbolSize,
          step: symbolSizeStep,
          onChanged: (size) => save(logo.copyWith(size: size)),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            ExcludeSemantics(child: Text('Launcher crop', style: label)),
            Section(
              label: 'Launcher crop',
              child: FourCells(
                // The longest name, "Rounded", is 62 px wide, and the button
                // adds 4 px on both sides.
                minWidth: 70,
                gap: 10,
                rowGap: 10,
                children: [
                  for (final (i, (name, corner)) in _crops.indexed)
                    _cropButton(project, i, name, corner),
                ],
              ),
            ),
          ],
        ),
        CheckTile(
          title: 'Show keylines and safe zone',
          value: _guides,
          onChanged: () => setState(() => _guides = !_guides),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Heading('Files in the set', level: 2, style: t.heading(22)),
            for (final (name, size) in _files)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: t.lavender)),
                ),
                child: Row(
                  spacing: 16,
                  children: [
                    Expanded(child: Text(name)),
                    Text(
                      size,
                      style: context.text.bodyMedium!.copyWith(color: t.muted),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  List<Widget> _colours(
    Project project,
    LogoPicture? picture,
    ValueChanged<Logo> save,
  ) {
    final t = context.tokens;
    final logo = project.logo;
    final brand = brandColours(t, project, picture);
    final (background, initials) = coloursOfLogo(t, logo);
    final hasPicture = logo.hasSymbol && picture != null;
    return [
      ColourPicker(
        label: 'Background',
        presets: {
          for (final backdrop in Backdrop.values)
            backdrop: (backdrop.label, logoColours(t, backdrop).$1),
        },
        preset: logo.ownBackground == null ? logo.background : null,
        colour: background,
        suggestions: iconBackgrounds(brand),
        suggestionsLabel: hasPicture
            ? 'Suggested, to make your logo stand out'
            : 'Suggested, to go with your icon',
        contrastWith: hasPicture ? 'your logo' : 'the initials',
        contrast: (colour) => contrastOf(
          colour,
          hasPicture
              ? brand.first
              : colour == background
              ? initials
              : coloursOfLogo(
                  t,
                  logo.withBackground(
                    logo.background,
                    own: colour,
                    shade: colour,
                  ),
                ).$2,
        ),
        goal: visibleContrast,
        onPreset: (backdrop) => save(
          logo.withBackground(backdrop, shade: logoColours(t, backdrop).$1),
        ),
        onPicked: (colour) => save(
          logo.withBackground(logo.background, own: colour, shade: colour),
        ),
      ),
      // A picture has its own colours.
      if (!logo.hasSymbol)
        ColourPicker(
          label: 'Initials color',
          colour: initials,
          suggestions: textColours(background, brand),
          suggestionsLabel: 'Suggested, with a strong contrast',
          contrastWith: 'the background',
          contrast: (colour) => contrastOf(colour, background),
          goal: visibleContrast,
          onPicked: (colour) => save(logo.withInitials(colour)),
          onReset: logo.ownInitials == null
              ? null
              : () => save(logo.withInitials(null)),
        ),
    ];
  }

  Widget _cropButton(Project project, int i, String name, double corner) {
    final t = context.tokens;
    final selected = i == _crop;
    return Selectable(
      selected: selected,
      child: TextButton(
        onPressed: () => setState(() => _crop = i),
        style: t
            .plainLink(
              context.text.bodyMedium!.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
              t.ink,
            )
            .copyWith(
              padding: const WidgetStatePropertyAll(
                EdgeInsets.fromLTRB(2, 12, 2, 8),
              ),
              backgroundColor: WidgetStatePropertyAll(
                selected ? t.lavenderPale : t.surface,
              ),
              shape: t.controlShape(radius: 16),
              side: WidgetStatePropertyAll(
                BorderSide(color: selected ? t.violet : t.lavender, width: 2),
              ),
            ),
        child: Column(
          spacing: 6,
          children: [
            AppIcon(project: project, size: 48, corner: corner),
            Text(name, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Future<void> _upload(Project project) async {
    final symbol = context.read<SymbolCubit>();
    final tokens = context.tokens;
    final file = await context.read<Browser>().pickFile('image/png');
    if (file == null || !mounted) return;
    final facts = await inspectImage(file.bytes);
    if (facts == null || !facts.png) {
      return _report('${file.name} is not a PNG that opens. Choose another.');
    }
    final ui.Image image;
    try {
      image = await decodeImage(file.bytes);
    } on Object {
      return _report('${file.name} could not be read. Choose another.');
    }
    final reach = await LogoArt(
      tokens,
      project.copyWith(logo: const Logo(hasSymbol: true)),
      image,
    ).measureReach();
    if (reach == 0) {
      return _report('${file.name} is completely transparent. Choose another.');
    }
    try {
      await symbol.replace(project, file.bytes, image);
    } on Object {
      return _report(
        'The picture could not be saved. Allow this site to store data in '
        'your browser, then try again.',
      );
    }
    if (!mounted) return;
    // Start at a size that no launcher crops.
    final safe = largestSafeSize(reach);
    await context.updateProject(
      (now) => now.copyWith(
        logo: now.logo.copyWith(
          hasSymbol: true,
          size: safe < 100 ? safe : 100,
          exportedAs: '',
        ),
      ),
    );
    _report(
      facts.alpha
          ? null
          : 'This picture has no transparent background, so the themed icon '
                'will be a plain square.',
    );
  }

  Future<void> _useInitials(Project project) async {
    final symbol = context.read<SymbolCubit>();
    final saved = await context.saveProject(
      project.copyWith(
        logo: project.logo.copyWith(hasSymbol: false, size: 100),
      ),
    );
    if (!saved) return;
    _report(null);
    // The initials already show, and the next upload replaces a leftover.
    await symbol.clear(project).catchError((Object _) {});
  }

  Future<void> _export(Project project, LogoArt art) async {
    setState(() => _busy = true);
    final browser = context.read<Browser>();
    try {
      final files = await drawIconFiles(art, browser.deflate);
      final images = {
        ImageKind.playIcon: (await inspectImage(files[IconFiles.googlePlay]!))!,
        ImageKind.appStoreIcon: (await inspectImage(
          files[IconFiles.appStore]!,
        ))!,
      };
      browser.download(
        '${project.packageId.split('.').last}-icons.zip',
        zipFiles(files),
      );
      if (!mounted) return;
      await context.updateProject(
        (now) => now.copyWith(
          images: {...now.images, ...images},
          logo: now.logo.copyWith(exportedAs: project.iconDesign),
        ),
      );
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The icon set could not be exported. Try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _report(String? problem) {
    if (mounted) setState(() => _problem = problem);
  }
}

/// Android's whole icon layer, with the part that a launcher shows filled in.
class _PreviewPainter extends CustomPainter {
  const _PreviewPainter(this.art, this.corner, this.guides);

  final LogoArt art;
  final double corner;
  final bool guides;

  @override
  void paint(Canvas canvas, Size size) {
    final t = art.tokens;
    final layer = AdaptiveIcon.layer.value;
    final visible = AdaptiveIcon.visible.value;
    final safe = AdaptiveIcon.safeZone.value;
    // Draw in dp, so that every measure comes from Android's guide.
    canvas.scale(size.width / layer);
    final hairline = layer / size.width;
    final centre = Offset(layer / 2, layer / 2);
    final frame = Rect.fromLTWH(0, 0, layer, layer);
    final shown = Rect.fromCenter(
      center: centre,
      width: visible,
      height: visible,
    );
    canvas.drawRect(frame, Paint()..color = t.lavenderPale);
    if (guides) {
      final lines = Path()
        ..addPolygon([frame.topLeft, frame.bottomRight], false)
        ..addPolygon([frame.topRight, frame.bottomLeft], false)
        ..addPolygon([frame.topCenter, frame.bottomCenter], false)
        ..addPolygon([frame.centerLeft, frame.centerRight], false);
      for (final at in [shown.left, shown.right]) {
        lines
          ..addPolygon([Offset(at, 0), Offset(at, layer)], false)
          ..addPolygon([Offset(0, at), Offset(layer, at)], false);
      }
      canvas.drawPath(lines, strokePaint(t.lavenderStrong, 1.5 * hairline));
    }
    paintDashed(
      canvas,
      Path()..addRect(frame.deflate(hairline)),
      strokePaint(t.lilac, 2 * hairline)..strokeCap = StrokeCap.butt,
      1.6,
      1.4,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(shown, Radius.circular(visible * corner)),
      Paint()..color = art.background,
    );
    art.paintSymbol(canvas, centre, safe * art.size / 100);
    if (guides) {
      paintDashed(
        canvas,
        Path()..addOval(Rect.fromCircle(center: centre, radius: safe / 2)),
        strokePaint(art.colour, 2 * hairline)..strokeCap = StrokeCap.butt,
        0.8,
        1.2,
      );
    }
  }

  @override
  bool shouldRepaint(_PreviewPainter old) => true;
}
