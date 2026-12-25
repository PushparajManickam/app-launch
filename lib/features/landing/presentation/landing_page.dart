import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/heading.dart';
import 'hero_art.dart';
import 'spec_table.dart';
import 'stages.dart';
import 'tool_previews.dart';

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

/// A part of the page that the header links to.
class _Part {
  final band = GlobalKey();
  final title = FocusNode();
}

class _LandingPageState extends State<LandingPage> {
  final _stages = _Part();
  final _tools = _Part();
  final _specs = _Part();

  @override
  void dispose() {
    for (final part in [_stages, _tools, _specs]) {
      part.title.dispose();
    }
    super.dispose();
  }

  Future<void> _goTo(_Part part) {
    part.title.requestFocus();
    return Scrollable.ensureVisible(
      part.band.currentContext!,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 350),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      body: SingleChildScrollView(
        primary: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Band(
              color: t.lavender,
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: _Header(
                sections: [
                  ('How it works', () => _goTo(_stages)),
                  ('Tools', () => _goTo(_tools)),
                  ('Store specs', () => _goTo(_specs)),
                ],
              ),
            ),
            _Band(
              color: t.lavender,
              padding: const EdgeInsets.only(top: 48, bottom: 88),
              child: const _Hero(),
            ),
            _Band(
              key: _stages.band,
              child: Stages(title: _stages.title),
            ),
            _Band(
              key: _tools.band,
              color: t.lavenderPale,
              child: ToolPreviews(title: _tools.title),
            ),
            _Band(
              key: _specs.band,
              child: SpecTable(title: _specs.title),
            ),
            const _Band(
              padding: EdgeInsets.only(bottom: 72),
              child: _ClosingBanner(),
            ),
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: t.lavender)),
              ),
              child: const _Band(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: _Footer(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A full-width strip with its content held to 1240 px.
class _Band extends StatelessWidget {
  const _Band({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.symmetric(vertical: 96),
  });

  final Widget child;
  final Color? color;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    color: color,
    padding: padding,
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1240),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.sections});

  final List<(String, AsyncCallback)> sections;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final menu = Wrap(
      spacing: 28,
      runSpacing: 4,
      children: [
        for (final (label, onPressed) in sections)
          TextButton(
            onPressed: onPressed,
            style: t.plainLink(
              context.text.bodyLarge!.copyWith(fontWeight: FontWeight.w500),
              t.ink,
            ),
            child: Text(label),
          ),
      ],
    );
    final dashboard = FilledButton(
      onPressed: () => context.go(Routes.overview),
      style: t.lightButton.copyWith(
        minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 20),
        ),
        textStyle: WidgetStatePropertyAll(
          context.text.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      child: const Text('Open dashboard'),
    );
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < context.scaled(760)
          ? Wrap(
              spacing: 32,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [const Brand(), menu, dashboard],
            )
          : Row(
              spacing: 32,
              children: [
                const Brand(),
                Expanded(
                  child: Align(alignment: Alignment.centerRight, child: menu),
                ),
                dashboard,
              ],
            ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 28,
      children: [
        PageHeading(
          'Your app works. Now get it in the stores.',
          style: t.heading(
            context.fluid(0.054, 44, 78),
            weight: FontWeight.w700,
            height: 1,
          ),
        ),
        Text(
          'AppLaunch walks you through the last stretch: icon, screenshots, '
          'signed builds, listing text and review forms for Google Play and '
          'the App Store.',
          style: context.text.bodyLarge!.copyWith(
            fontSize: 20,
            color: t.inkSoft,
          ),
        ),
        Wrap(
          spacing: 24,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton(
              onPressed: () => context.go(Routes.setup),
              child: const Text('Set up your first app'),
            ),
            TextButton(
              onPressed: () => context.go(Routes.validator),
              style: ButtonStyle(
                foregroundColor: WidgetStatePropertyAll(t.violetDark),
                textStyle: WidgetStatePropertyAll(
                  context.text.labelLarge!.copyWith(
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              child: const Text('Check assets you already have'),
            ),
          ],
        ),
      ],
    );
    const art = Center(child: HeroArt());
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < context.scaled(736)
          ? Column(spacing: 56, children: [words, art])
          : Row(
              spacing: 56,
              children: [
                Expanded(child: words),
                const Expanded(child: art),
              ],
            ),
    );
  }
}

class _ClosingBanner extends StatelessWidget {
  const _ClosingBanner();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final words = Heading(
      'Start with a name and a platform. The checklist builds itself.',
      level: 2,
      style: t.heading(
        context.fluid(0.04, 32, 54),
        height: 1.05,
        color: t.surface,
      ),
    );
    final button = FilledButton(
      onPressed: () => context.go(Routes.setup),
      style: t.lightButton.copyWith(shape: t.controlShape(line: t.surface)),
      child: const Text('Set up your first app'),
    );
    return Container(
      decoration: BoxDecoration(
        color: t.violet,
        borderRadius: BorderRadius.circular(t.bannerRadius),
      ),
      padding: EdgeInsets.all(context.fluid(0.05, 36, 72)),
      child: LayoutBuilder(
        builder: (context, box) => box.maxWidth < context.scaled(620)
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 28,
                children: [words, button],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                spacing: 48,
                children: [
                  Flexible(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 702),
                      child: words,
                    ),
                  ),
                  button,
                ],
              ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final about = Text(
      'AppLaunch, open source and built with Flutter',
      style: context.text.bodyMedium!.copyWith(color: context.tokens.muted),
    );
    final links = [
      TextButton(
        onPressed: () => context.go(Routes.checklist),
        child: const Text('Publishing checklist'),
      ),
      TextButton(
        onPressed: () => context.go(Routes.release),
        child: const Text('Release guides'),
      ),
    ];
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < context.scaled(760)
          ? Wrap(spacing: 28, runSpacing: 8, children: [about, ...links])
          : Row(
              spacing: 28,
              children: [
                Expanded(child: about),
                ...links,
              ],
            ),
    );
  }
}
