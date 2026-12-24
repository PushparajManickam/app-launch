import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/store_limits.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/heading.dart';

String _px(PixelSize size) => '${size.width} × ${size.height} px';

final _rows = [
  (
    'Store icon',
    '${_px(PlayLimits.icon.value)}, PNG, '
        'up to ${PlayLimits.iconKilobytes.value ~/ 1024} MB',
    '${_px(AppStoreLimits.icon.value)}, no transparency',
  ),
  (
    'App name',
    '${PlayLimits.appName.value} characters',
    '${AppStoreLimits.appName.value} characters',
  ),
  (
    'Short text',
    'Short description, ${PlayLimits.shortDescription.value} characters',
    'Subtitle, ${AppStoreLimits.subtitle.value} characters',
  ),
  (
    'Phone screenshots',
    '${PlayLimits.minPhoneScreenshots.value} to '
        '${PlayLimits.maxPhoneScreenshots.value}',
    '${AppStoreLimits.minScreenshots.value} to '
        '${AppStoreLimits.maxScreenshots.value}',
  ),
  (
    'Banner',
    'Feature graphic, ${_px(PlayLimits.featureGraphic.value)}',
    'Not needed',
  ),
  (
    'Upload file',
    'Android App Bundle (.aab)',
    'Archive uploaded from Xcode (.ipa)',
  ),
];

class SpecTable extends StatelessWidget {
  const SpecTable({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final body = context.text.bodyLarge!;
    final strong = body.copyWith(fontWeight: FontWeight.w600);
    Widget cell(String text, TextStyle style) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      child: Text(text, style: style),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Heading(
          'What each store asks for',
          level: 2,
          style: t.heading(context.fluid(0.034, 32, 46), height: 1.08),
        ),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 684),
          child: Text(
            'The validator checks your files against these limits, so you do '
            'not have to keep them in your head.',
            style: body.copyWith(fontSize: 18, color: t.muted),
          ),
        ),
        const SizedBox(height: 36),
        LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Container(
              width: math.max(640, box.maxWidth),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(t.cardRadius),
              ),
              foregroundDecoration: BoxDecoration(
                border: Border.all(color: t.line),
                borderRadius: BorderRadius.circular(t.cardRadius),
              ),
              child: Table(
                columnWidths: const {
                  0: FlexColumnWidth(28),
                  1: FlexColumnWidth(36),
                  2: FlexColumnWidth(36),
                },
                border: TableBorder(
                  horizontalInside: BorderSide(color: t.lavender),
                ),
                children: [
                  TableRow(
                    decoration: BoxDecoration(color: t.lavender),
                    children: [
                      cell('Asset', strong),
                      cell('Google Play', strong),
                      cell('App Store', strong),
                    ],
                  ),
                  for (final (asset, play, apple) in _rows)
                    TableRow(
                      children: [
                        cell(asset, strong),
                        cell(play, body),
                        cell(apple, body),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
