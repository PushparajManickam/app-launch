import 'dart:math' as math;

import 'package:flutter/semantics.dart' show SemanticsRole;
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
  const SpecTable({super.key, required this.title});

  final FocusNode title;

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
          focusNode: title,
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
        _SidewaysScroll(
          label: 'Store limits, scrolls sideways',
          minWidth: math.max(640, context.scaled(480)),
          child: Container(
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
                    for (final name in const [
                      'Asset',
                      'Google Play',
                      'App Store',
                    ])
                      Semantics(
                        role: SemanticsRole.columnHeader,
                        child: cell(name, strong),
                      ),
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
      ],
    );
  }
}

/// Scrolls sideways where the window is narrower than [minWidth]. The Tab key
/// then stops here, so that the arrow keys can scroll it.
class _SidewaysScroll extends StatefulWidget {
  const _SidewaysScroll({
    required this.label,
    required this.minWidth,
    required this.child,
  });

  final String label;
  final double minWidth;
  final Widget child;

  @override
  State<_SidewaysScroll> createState() => _SidewaysScrollState();
}

class _SidewaysScrollState extends State<_SidewaysScroll> {
  final _node = FocusNode();
  bool _focused = false;

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= widget.minWidth) return widget.child;
        return Container(
          foregroundDecoration: _focused
              ? ShapeDecoration(
                  shape: t.controlShape(radius: t.cardRadius).resolve({
                    WidgetState.focused,
                  }),
                )
              : null,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              label: widget.label,
              focusable: true,
              focused: _focused,
              onFocus: _node.requestFocus,
              child: Focus(
                focusNode: _node,
                includeSemantics: false,
                onFocusChange: (focused) => setState(() => _focused = focused),
                child: SizedBox(width: widget.minWidth, child: widget.child),
              ),
            ),
          ),
        );
      },
    );
  }
}
