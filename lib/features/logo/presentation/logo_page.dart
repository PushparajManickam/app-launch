import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/browser/browser.dart';
import '../../../core/router/app_router.dart';
import '../../../core/store_limits.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/check_tile.dart';
import '../../../core/widgets/heading.dart';
import '../../../core/widgets/kolam.dart';
import '../../../core/widgets/selectable.dart';
import '../../project/domain/image_facts.dart';
import '../../project/domain/logo.dart';
import '../../project/domain/project.dart';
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
    final symbol = context.watch<SymbolCubit>().state;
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
        style: context.smallButton,
        child: Text(_busy ? 'Exporting' : 'Export icon set'),
      ),
      content: (project, _) {
        final art = LogoArt(context.tokens, project, symbol);
        _measure(art);
        final preview = _preview(art);
        final controls = _controls(project, art);
        return LayoutBuilder(
          builder: (context, box) => box.maxWidth < 660
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 32,
                  children: [preview, controls],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 40,
                  children: [
                    Expanded(flex: 3, child: preview),
                    Expanded(flex: 2, child: controls),
                  ],
                ),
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

  Widget _controls(Project project, LogoArt art) {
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
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text('Background', style: label),
            Wrap(
              children: [
                for (final background in LogoBackground.values)
                  _Swatch(
                    label: background.label,
                    colour: logoColours(t, background).$1,
                    selected: background == logo.background,
                    onPressed: () =>
                        save(logo.copyWith(background: background)),
                  ),
              ],
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Symbol size', style: label)),
                ExcludeSemantics(
                  child: Text(
                    '${logo.size}%',
                    style: label!.copyWith(
                      fontWeight: FontWeight.w500,
                      color: t.muted,
                    ),
                  ),
                ),
              ],
            ),
            MergeSemantics(
              child: Semantics(
                label: 'Symbol size',
                child: Slider(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 10,
                  ),
                  min: minSymbolSize.toDouble(),
                  max: maxSymbolSize.toDouble(),
                  divisions: (maxSymbolSize - minSymbolSize) ~/ symbolSizeStep,
                  value: logo.size.toDouble(),
                  semanticFormatterCallback: (value) => '${value.round()}%',
                  onChanged: (value) =>
                      save(logo.copyWith(size: value.round())),
                ),
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text('Launcher crop', style: label),
            Row(
              spacing: 10,
              children: [
                for (final (i, (name, corner)) in _crops.indexed)
                  Expanded(child: _cropButton(project, i, name, corner)),
              ],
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
              side: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.focused)
                    ? BorderSide(color: t.lavenderMid, width: 3, strokeAlign: 3)
                    : BorderSide(
                        color: selected ? t.violet : t.lavender,
                        width: 2,
                      ),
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
      await symbol.replace(file.bytes, image);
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
    await symbol.clear().catchError((Object _) {});
  }

  Future<void> _export(Project project, LogoArt art) async {
    setState(() => _busy = true);
    final browser = context.read<Browser>();
    try {
      final files = await drawIconFiles(art);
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

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.label,
    required this.colour,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final Color colour;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: 64,
      height: 64,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        border: Border.all(
          color: selected ? t.violet : Colors.transparent,
          width: 3,
        ),
        borderRadius: BorderRadius.circular(21),
      ),
      child: Selectable(
        selected: selected,
        label: label,
        child: TextButton(
          onPressed: onPressed,
          style: ButtonStyle(
            backgroundColor: WidgetStatePropertyAll(colour),
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            ),
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? BorderSide(color: t.lavenderMid, width: 3, strokeAlign: 3)
                  : BorderSide(color: t.lavenderMid),
            ),
          ),
          child: const SizedBox(),
        ),
      ),
    );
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
