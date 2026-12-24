import 'dart:async';

import 'package:flutter/semantics.dart' show SemanticsRole;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/browser/browser.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section.dart';
import '../../../core/widgets/selectable.dart';
import '../../project/domain/image_facts.dart';
import '../../project/domain/project.dart';
import '../../project/presentation/save_project.dart';
import '../../project/presentation/workspace_page.dart';
import '../data/image_inspector.dart';
import '../domain/asset_checks.dart';
import '../domain/image_rules.dart';

class ValidatorPage extends StatefulWidget {
  const ValidatorPage({super.key});

  @override
  State<ValidatorPage> createState() => _ValidatorPageState();
}

class _ValidatorPageState extends State<ValidatorPage> {
  ImageKind? _kind;
  ({String text, bool bad})? _result;
  int _filter = 0;

  static List<AssetCheck> _checks(Project project) {
    final checks = [
      for (final store in Store.values)
        if (project.stores.contains(store)) ...assetChecks(store, project),
    ];
    return [
      ...checks.where((check) => check.fix != null),
      ...checks.where((check) => check.fix == null),
    ];
  }

  @override
  Widget build(BuildContext context) => WorkspacePage(
    route: Routes.validator,
    gap: 26,
    title: (project, _) =>
        switch (_checks(project).where((c) => c.fix != null).length) {
          0 => 'All checks passed',
          1 => '1 check needs a fix',
          final bad => '$bad checks need a fix',
        },
    summary: (project, _) {
      final checks = _checks(project);
      final passed = checks.where((c) => c.fix == null).length;
      final stores = [
        for (final store in Store.values)
          if (project.stores.contains(store)) store.label,
      ];
      return '$passed of ${checks.length} checks passed against '
          '${stores.join(' and ')} rules.';
    },
    content: (project, _) {
      final checks = _checks(project);
      final filters = <(String, bool Function(AssetCheck))>[
        ('All ', (_) => true),
        ('Needs a fix, ', (c) => c.fix != null),
        if (project.stores.length > 1)
          for (final store in Store.values)
            ('${store.label}, ', (c) => c.store == store),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 26,
        children: [
          Section(label: 'Check an image', child: _checker(project)),
          Section(
            label: 'Filter results',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, (name, test)) in filters.indexed)
                  _filterButton(i, '$name${checks.where(test).length}'),
              ],
            ),
          ),
          _Results(checks.where(filters[_filter].$2).toList()),
        ],
      );
    },
  );

  Widget _checker(Project project) {
    final t = context.tokens;
    final kinds = ImageKind.values
        .where((kind) => project.stores.contains(kind.store))
        .toList();
    final kind = _kind ?? kinds.first;
    final label = context.text.bodyMedium!.copyWith(
      fontWeight: FontWeight.w600,
    );
    final select = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        ExcludeSemantics(child: Text('Check an image as', style: label)),
        Semantics(
          label: 'Check an image as',
          child: DropdownButtonFormField<ImageKind>(
            initialValue: kind,
            isExpanded: true,
            // Both let the field grow with large text.
            isDense: false,
            itemHeight: null,
            style: context.text.bodyMedium,
            dropdownColor: t.surface,
            elevation: 2,
            borderRadius: BorderRadius.circular(t.controlRadius),
            decoration: const InputDecoration(
              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            ),
            selectedItemBuilder: (_) => [
              for (final kind in kinds) Text(_describe(kind)),
            ],
            items: [
              for (final kind in kinds)
                DropdownMenuItem(value: kind, child: _Entry(_describe(kind))),
            ],
            onChanged: (kind) => setState(() {
              _kind = kind;
              _result = null;
            }),
          ),
        ),
      ],
    );
    final button = FilledButton(
      onPressed: () => unawaited(_check(kind)),
      style: context.smallButton,
      child: const Text('Choose image'),
    );
    final result = _result;
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: 24,
        horizontal: context.fluid(0.024, 18, 32),
      ),
      decoration: BoxDecoration(
        color: t.lavender,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          LayoutBuilder(
            builder: (context, box) => box.maxWidth < context.scaled(560)
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 18,
                    children: [select, button],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 32,
                    children: [
                      Flexible(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: context.scaled(340),
                          ),
                          child: select,
                        ),
                      ),
                      button,
                    ],
                  ),
          ),
          Semantics(
            liveRegion: true,
            child: Text(
              result?.text ??
                  'The image is checked in your browser and is not uploaded.',
              style: context.text.bodyMedium!.copyWith(
                fontWeight: FontWeight.w500,
                color: result?.bad ?? false ? t.warnText : t.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterButton(int i, String label) {
    final t = context.tokens;
    final selected = i == _filter;
    return Selectable(
      selected: selected,
      child: TextButton(
        onPressed: () => setState(() => _filter = i),
        style: t
            .plainLink(
              context.text.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
              t.violetDark,
            )
            .copyWith(
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 18),
              ),
              backgroundColor: WidgetStatePropertyAll(
                selected ? t.lavenderTint : t.surface,
              ),
              side: WidgetStatePropertyAll(
                BorderSide(color: selected ? t.violet : t.line, width: 2),
              ),
            ),
        child: Text(label),
      ),
    );
  }

  Future<void> _check(ImageKind kind) async {
    final file = await context.read<Browser>().pickFile('image/png,image/jpeg');
    if (file == null) return;
    final facts = await inspectImage(file.bytes);
    if (!mounted) return;
    if (facts == null) {
      setState(
        () => _result = (
          text: '${file.name} could not be read. Choose a PNG or JPEG image.',
          bad: true,
        ),
      );
      return;
    }
    final fixes = kind.fixes(facts);
    setState(
      () => _result = fixes.isEmpty
          ? (text: '${file.name} passes.', bad: false)
          : (
              text:
                  '${file.name} needs a fix. It is ${kind.describe(facts)}. '
                  '${fixes.join(' ')}',
              bad: true,
            ),
    );
    await context.updateProject(
      (project) => project.copyWith(images: {...project.images, kind: facts}),
    );
  }
}

String _describe(ImageKind kind) => '${kind.label}, ${kind.sizeText}';

/// An entry of the open list, with a ring while it has the focus.
class _Entry extends StatelessWidget {
  const _Entry(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      shape: context.tokens.controlShape(radius: 8).resolve({
        if (Focus.of(context).hasFocus) WidgetState.focused,
      }),
    ),
    child: Text(text),
  );
}

class _Results extends StatelessWidget {
  const _Results(this.checks);

  final List<AssetCheck> checks;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    if (checks.isEmpty) {
      return Text('Nothing needs a fix.', style: context.text.bodyLarge);
    }
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < context.scaled(760)
          ? Column(
              children: [for (final check in checks) _card(context, check)],
            )
          : DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: Border.all(color: t.line),
                borderRadius: BorderRadius.circular(18),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Table(
                  columnWidths: const {
                    0: FlexColumnWidth(24),
                    1: FlexColumnWidth(15),
                    2: FlexColumnWidth(25),
                    3: FlexColumnWidth(36),
                  },
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  children: [
                    TableRow(
                      decoration: BoxDecoration(color: t.lavenderPale),
                      children: [
                        for (final name in const [
                          'Asset',
                          'Store',
                          'Found',
                          'Result',
                        ])
                          Semantics(
                            role: SemanticsRole.columnHeader,
                            child: _cell(_strong(context, name)),
                          ),
                      ],
                    ),
                    for (final check in checks)
                      TableRow(
                        decoration: BoxDecoration(
                          border: Border(top: BorderSide(color: t.lavender)),
                        ),
                        children: [
                          _cell(_strong(context, check.asset)),
                          _cell(Text(check.store.label)),
                          _cell(Text(check.found)),
                          _cell(
                            Align(
                              alignment: Alignment.centerLeft,
                              child: _badge(context, check),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  /// On a phone the results would be off screen in a wide table.
  Widget _card(BuildContext context, AssetCheck check) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 14),
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: context.tokens.lavender)),
    ),
    child: MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          _strong(context, check.asset),
          Text(
            '${check.store.label}: ${check.found}',
            style: context.text.bodyMedium!.copyWith(
              color: context.tokens.muted,
            ),
          ),
          _badge(context, check),
        ],
      ),
    ),
  );

  Widget _strong(BuildContext context, String text) => Text(
    text,
    style: context.text.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
  );

  Widget _cell(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 20),
    child: child,
  );

  Widget _badge(BuildContext context, AssetCheck check) {
    final t = context.tokens;
    final fix = check.fix;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      decoration: BoxDecoration(
        color: fix == null ? t.lavenderTint : t.warnBg,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        fix ?? 'Passed',
        style: context.text.bodyMedium!.copyWith(
          fontWeight: FontWeight.w500,
          color: fix == null ? t.violetDark : t.warnText,
        ),
      ),
    );
  }
}
