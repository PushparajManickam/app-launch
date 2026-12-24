import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/heading.dart';

/// Brand, Build, Validate, Publish.
class Stages extends StatelessWidget {
  const Stages({super.key, required this.title});

  final FocusNode title;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final stages = [
      (
        'Brand',
        'Design the icon once and export every size both platforms ask for.',
        t.violet,
        t.surface,
        t.violet,
      ),
      (
        'Build',
        'Version, sign and bundle, with the exact command for each step.',
        t.lilacDeep,
        t.surface,
        t.lavenderMid,
      ),
      (
        'Validate',
        'Catch a wrong size or a transparent icon before the store does.',
        t.lavenderStrong,
        t.ink,
        t.lavenderStrong,
      ),
      (
        'Publish',
        'Work through the listing and policy forms, then send it for review.',
        t.lavender,
        t.ink,
        null,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 48,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 736),
          child: Heading(
            'Four stages, and you always know which one you are in',
            level: 2,
            focusNode: title,
            style: t.heading(context.fluid(0.034, 32, 46), height: 1.08),
          ),
        ),
        LayoutBuilder(
          builder: (context, box) {
            final columns = (box.maxWidth / context.scaled(230)).floor().clamp(
              1,
              4,
            );
            return Wrap(
              runSpacing: 40,
              children: [
                for (final (i, stage) in stages.indexed)
                  SizedBox(
                    width: box.maxWidth / columns,
                    child: _Stage(i + 1, stage),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage(this.number, this.stage);

  final int number;
  final (String, String, Color, Color, Color?) stage;

  @override
  Widget build(BuildContext context) {
    final (name, text, chip, onChip, line) = stage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: context.scaled(48),
              height: context.scaled(48),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: chip,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '$number',
                style: context.tokens.heading(22, color: onChip),
              ),
            ),
            if (line != null)
              Expanded(child: Container(height: 4, color: line)),
          ],
        ),
        const SizedBox(height: 20),
        Heading(name, level: 3, style: context.text.headlineSmall),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(right: 28),
          child: Text(
            text,
            style: context.text.bodyLarge!.copyWith(
              color: context.tokens.muted,
            ),
          ),
        ),
      ],
    );
  }
}
