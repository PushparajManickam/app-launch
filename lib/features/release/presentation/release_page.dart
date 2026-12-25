import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/heading.dart';
import '../../../core/widgets/selectable.dart';
import '../../project/domain/project.dart';
import '../../project/presentation/save_project.dart';
import '../../project/presentation/workspace_page.dart';
import '../domain/release_steps.dart';

const _platforms = {Store.googlePlay: 'Android', Store.appStore: 'iOS'};

class ReleasePage extends StatefulWidget {
  const ReleasePage({super.key, this.openStep});

  /// Id of the step to show first, instead of the next one to do.
  final String? openStep;

  @override
  State<ReleasePage> createState() => _ReleasePageState();
}

class _ReleasePageState extends State<ReleasePage> {
  final _panel = GlobalKey();

  /// Steps the user opened, by store.
  late final _opened = <Store, String>{};

  @override
  Widget build(BuildContext context) => WorkspacePage(
    route: Routes.release,
    storeLabels: _platforms,
    title: (_, _) => 'Build and sign the release',
    summary: (project, store) {
      final steps = releaseSteps(store, project);
      final done = steps.where((s) => project.done.contains(s.id)).length;
      return done == steps.length
          ? 'All $done steps done for ${_platforms[store]}'
          : '$done of ${steps.length} steps done for ${_platforms[store]}';
    },
    content: (project, store) {
      final steps = releaseSteps(store, project);
      final next = steps.indexWhere((s) => !project.done.contains(s.id));
      final wanted = _opened[store] ?? widget.openStep;
      var open = steps.indexWhere((s) => s.id == wanted);
      if (open < 0) open = next < 0 ? 0 : next;
      // Pin it, so that ticking a step does not jump to another one.
      _opened[store] = steps[open].id;
      return LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 640;
          final list = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              for (final (i, step) in steps.indexed)
                _StepButton(
                  number: i + 1,
                  title: step.title,
                  done: project.done.contains(step.id),
                  next: i == next,
                  open: i == open,
                  onPressed: () {
                    setState(() => _opened[store] = step.id);
                    if (!wide) unawaited(_showPanel());
                  },
                ),
            ],
          );
          final panel = _StepPanel(
            key: _panel,
            step: steps[open],
            done: project.done.contains(steps[open].id),
            onToggle: () =>
                context.saveProject(project.toggled(steps[open].id)),
          );
          return wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 40,
                  children: [
                    Expanded(flex: 2, child: list),
                    Expanded(flex: 3, child: panel),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 32,
                  children: [list, panel],
                );
        },
      );
    },
  );

  /// On a phone the panel is below the list, out of sight.
  Future<void> _showPanel() async {
    await WidgetsBinding.instance.endOfFrame;
    final panel = _panel.currentContext;
    if (panel == null || !panel.mounted) return;
    await Scrollable.ensureVisible(
      panel,
      duration: MediaQuery.disableAnimationsOf(panel)
          ? Duration.zero
          : const Duration(milliseconds: 350),
      curve: Curves.easeOut,
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.number,
    required this.title,
    required this.done,
    required this.next,
    required this.open,
    required this.onPressed,
  });

  final int number;
  final String title;
  final bool done;
  final bool next;
  final bool open;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Selectable(
      selected: open,
      child: TextButton(
        onPressed: onPressed,
        style: t
            .plainLink(context.text.bodyLarge!, t.ink)
            .copyWith(
              alignment: Alignment.centerLeft,
              minimumSize: const WidgetStatePropertyAll(Size(44, 64)),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
              backgroundColor: WidgetStatePropertyAll(open ? t.lavender : null),
            ),
        child: Row(
          spacing: 16,
          children: [
            ExcludeSemantics(
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: done ? t.violet : t.surface,
                  border: Border.all(color: t.violet, width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: done
                    ? Icon(Icons.check, size: 22, color: t.surface)
                    : Text(
                        '$number',
                        textScaler: TextScaler.noScaling,
                        style: t.heading(18, color: t.violetDark),
                      ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    done
                        ? 'Done'
                        : next
                        ? 'Up next'
                        : 'Not started',
                    style: TextStyle(fontSize: 15, color: t.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepPanel extends StatelessWidget {
  const _StepPanel({
    super.key,
    required this.step,
    required this.done,
    required this.onToggle,
  });

  final ReleaseStep step;
  final bool done;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: EdgeInsets.all(context.fluid(0.03, 22, 40)),
      decoration: BoxDecoration(
        color: t.lavender,
        borderRadius: BorderRadius.circular(t.panelRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 22,
        children: [
          Semantics(
            liveRegion: true,
            child: Heading(
              step.title,
              level: 2,
              style: context.text.headlineMedium,
            ),
          ),
          Text(step.why, style: context.text.bodyLarge!.copyWith(fontSize: 18)),
          for (final block in step.blocks)
            // The key forgets "Copied" when another step opens.
            _CopyPanel(key: ValueKey(block), block: block),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text.rich(
              TextSpan(
                style: context.text.bodyMedium,
                children: [
                  const TextSpan(
                    text: 'Watch out: ',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: step.warning),
                ],
              ),
            ),
          ),
          FilledButton(
            onPressed: onToggle,
            style: done
                ? ButtonStyle(
                    backgroundColor: const WidgetStatePropertyAll(
                      Colors.transparent,
                    ),
                    foregroundColor: WidgetStatePropertyAll(t.violetDark),
                    side: WidgetStateProperty.resolveWith(
                      (states) => BorderSide(
                        color: t.violet,
                        width: states.contains(WidgetState.focused) ? 4 : 2,
                      ),
                    ),
                  )
                : null,
            child: Text(done ? 'Mark as not done' : 'Mark as done'),
          ),
        ],
      ),
    );
  }
}

class _CopyPanel extends StatefulWidget {
  const _CopyPanel({super.key, required this.block});

  final CopyBlock block;

  @override
  State<_CopyPanel> createState() => _CopyPanelState();
}

class _CopyPanelState extends State<_CopyPanel> {
  bool _copied = false;

  Future<void> _copy() async {
    try {
      await Clipboard.setData(ClipboardData(text: widget.block.code));
      if (mounted) setState(() => _copied = true);
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Your browser blocked copying. Select the text and copy it '
            'yourself.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 16, 16, 20),
      decoration: BoxDecoration(
        color: t.ink,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  widget.block.where,
                  style: context.text.bodyMedium!.copyWith(color: t.line),
                ),
              ),
              FilledButton(
                onPressed: _copy,
                style: ButtonStyle(
                  minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 18),
                  ),
                  textStyle: WidgetStatePropertyAll(
                    context.text.bodyMedium!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                child: Semantics(
                  liveRegion: true,
                  child: Text(_copied ? 'Copied' : 'Copy'),
                ),
              ),
            ],
          ),
          SelectableText(
            widget.block.code,
            style: TextStyle(
              fontFamily: codeFont,
              fontSize: 15,
              height: 1.65,
              color: t.surface,
            ),
          ),
        ],
      ),
    );
  }
}
