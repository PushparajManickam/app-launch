import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/four_cells.dart';
import '../../../core/widgets/heading.dart';
import '../../../core/widgets/kolam.dart';
import 'sample_screens.dart';

class ToolPreviews extends StatelessWidget {
  const ToolPreviews({super.key, required this.title});

  /// On the heading of the first tool.
  final FocusNode title;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 72,
    children: [
      _Tool(
        title: title,
        name: 'Logo studio',
        text:
            "See your icon under each launcher's crop while you edit. If "
            'something strays outside the safe zone, you will see it get cut '
            'off here first.',
        action: 'Open logo studio',
        route: Routes.logo,
        artFirst: true,
        art: const _Crops(),
      ),
      const _Tool(
        name: 'Screenshot studio',
        text:
            'Drop in raw captures, add a title, a caption and colors that fit '
            'your logo, place them where you like, and export '
            'the set at the pixel sizes each store accepts.',
        action: 'Open screenshot studio',
        route: Routes.screenshots,
        artFirst: false,
        art: SampleScreens(),
      ),
    ],
  );
}

class _Tool extends StatelessWidget {
  const _Tool({
    this.title,
    required this.name,
    required this.text,
    required this.action,
    required this.route,
    required this.artFirst,
    required this.art,
  });

  final FocusNode? title;
  final String name;
  final String text;
  final String action;
  final String route;
  final bool artFirst;
  final Widget art;

  @override
  Widget build(BuildContext context) {
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Heading(
          name,
          level: 2,
          style: context.tokens.heading(36),
          focusNode: title,
        ),
        const SizedBox(height: 14),
        Text(
          text,
          style: context.text.bodyLarge!.copyWith(
            fontSize: 18,
            color: context.tokens.muted,
          ),
        ),
        const SizedBox(height: 18),
        TextButton(onPressed: () => context.go(route), child: Text(action)),
      ],
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < context.scaled(704)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 32,
            children: [art, words],
          );
        }
        final wide = Expanded(flex: 3, child: art);
        final narrow = Expanded(flex: 2, child: words);
        return Row(
          spacing: 64,
          children: artFirst ? [wide, narrow] : [narrow, wide],
        );
      },
    );
  }
}

class _Crops extends StatelessWidget {
  const _Crops();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: context.fluid(0.04, 24, 48),
        horizontal: context.fluid(0.03, 18, 36),
      ),
      decoration: BoxDecoration(
        color: t.lavender,
        borderRadius: BorderRadius.circular(t.panelRadius),
      ),
      child: FourCells(
        // The longest name, "Rounded", is 66 px wide.
        minWidth: 66,
        gap: context.fluid(0.02, 10, 30),
        rowGap: 24,
        children: [
          for (final (name, radius) in const [
            ('Circle', 50.0),
            ('Squircle', 37.0),
            ('Rounded', 17.0),
            ('iOS', 23.0),
          ])
            Column(
              spacing: 14,
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: CustomPaint(painter: KolamIcon(t, radius)),
                ),
                Text(
                  name,
                  style: context.text.bodyMedium!.copyWith(
                    fontWeight: FontWeight.w500,
                    color: t.inkSoft,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
