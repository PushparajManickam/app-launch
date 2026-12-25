import 'package:flutter/semantics.dart' show SemanticsRole;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/heading.dart';
import '../../../core/widgets/section.dart';
import '../../../core/widgets/selectable.dart';
import '../../logo/presentation/app_icon.dart';
import '../domain/project.dart';
import 'project_cubit.dart';
import 'store_cubit.dart';

/// The frame of every /app/ screen: side menu, title, store switch, content.
class WorkspacePage extends StatefulWidget {
  const WorkspacePage({
    super.key,
    required this.route,
    required this.title,
    required this.summary,
    required this.content,
    this.titleSize = 40,
    this.gap = 28,
    this.switchName = 'Store',
    this.storeLabels,
    this.action,
  });

  final String route;
  final String Function(Project project, Store store) title;
  final String Function(Project project, Store store) summary;
  final Widget Function(Project project, Store store) content;
  final double titleSize;

  /// Between the title and the content.
  final double gap;

  /// What the store switch chooses.
  final String switchName;

  /// Shows the store switch, with these names.
  final Map<Store, String>? storeLabels;

  /// The page's main button, with the summary beside it as its status.
  final Widget Function(Project project, Store store)? action;

  @override
  State<WorkspacePage> createState() => _WorkspacePageState();
}

class _WorkspacePageState extends State<WorkspacePage> {
  /// Gets the focus from the skip link.
  final _title = FocusNode();

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final project = context.watch<ProjectCubit>().state;
    final store = context.watch<StoreCubit>().state;
    // Null for one frame after a delete, before the landing page opens.
    if (project == null) return const Scaffold();

    final t = context.tokens;
    final title = PageHeading(
      widget.title(project, store),
      focusNode: _title,
      style: t.heading(widget.titleSize, weight: FontWeight.w700, height: 1.05),
    );
    final action = widget.action?.call(project, store);
    final summary = Semantics(
      liveRegion: true,
      child: Text(
        widget.summary(project, store),
        style: action == null
            ? context.text.bodyLarge!.copyWith(fontSize: 18, color: t.muted)
            : context.text.bodyMedium!.copyWith(
                fontWeight: FontWeight.w500,
                color: t.inkSoft,
              ),
      ),
    );
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [title, summary],
    );
    final labels = widget.storeLabels;
    final tabs = labels != null && project.stores.length > 1
        ? Section(
            label: widget.switchName,
            child: _StoreTabs(labels: labels, selected: store),
          )
        : null;
    final main = Padding(
      padding: EdgeInsets.fromLTRB(
        context.fluid(0.03, 20, 44),
        36,
        context.fluid(0.03, 20, 44),
        48,
      ),
      child: LayoutBuilder(
        builder: (context, box) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: widget.gap,
          children: [
            if (action != null)
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 16,
                children: [
                  title,
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 18,
                    runSpacing: 8,
                    children: [summary, action],
                  ),
                ],
              )
            else if (tabs == null)
              heading
            else if (box.maxWidth < context.scaled(580))
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [heading, tabs],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 32,
                children: [
                  Expanded(child: heading),
                  tabs,
                ],
              ),
            widget.content(project, store),
          ],
        ),
      ),
    );

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final wide = box.maxWidth >= context.scaled(792);
              final menu = Section(
                role: SemanticsRole.navigation,
                label: 'Main',
                child: _SideNav(
                  project: project,
                  route: widget.route,
                  // One column also keeps large text from breaking in two.
                  columns: wide || box.maxWidth < context.scaled(240) ? 1 : 2,
                ),
              );
              final page = Section(role: SemanticsRole.main, child: main);
              return wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ColoredBox(
                          color: context.tokens.lavenderPale,
                          child: SizedBox(
                            width: 232,
                            child: Actions(
                              // The page keys scroll the content, also while
                              // the focus is in the menu.
                              actions: {
                                ScrollIntent: CallbackAction<ScrollIntent>(
                                  onInvoke: (intent) =>
                                      Actions.maybeInvoke(context, intent),
                                ),
                              },
                              child: SingleChildScrollView(
                                primary: false,
                                child: menu,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            primary: true,
                            child: page,
                          ),
                        ),
                      ],
                    )
                  : SingleChildScrollView(
                      primary: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ColoredBox(
                            color: context.tokens.lavenderPale,
                            child: menu,
                          ),
                          page,
                        ],
                      ),
                    );
            },
          ),
          _SkipLink(target: _title),
        ],
      ),
    );
  }
}

/// Takes keyboard users past the menu. It waits above the window until the
/// first press of the Tab key.
class _SkipLink extends StatefulWidget {
  const _SkipLink({required this.target});

  final FocusNode target;

  @override
  State<_SkipLink> createState() => _SkipLinkState();
}

class _SkipLinkState extends State<_SkipLink> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) => Positioned(
    top: _focused ? 16 : -200,
    // Covers the app's name.
    left: 20,
    child: FocusTraversalOrder(
      order: const NumericFocusOrder(0),
      child: FilledButton(
        onPressed: widget.target.requestFocus,
        onFocusChange: (focused) => setState(() => _focused = focused),
        style: context.smallButton,
        child: const Text('Skip to content'),
      ),
    ),
  );
}

class _SideNav extends StatelessWidget {
  const _SideNav({
    required this.project,
    required this.route,
    required this.columns,
  });

  final Project project;
  final String route;
  final int columns;

  static const _links = [
    ('Overview', Routes.overview),
    ('Logo studio', Routes.logo),
    ('Screenshots', Routes.screenshots),
    ('Validator', Routes.validator),
    ('Release', Routes.release),
    ('Checklist', Routes.checklist),
  ];

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 24,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Brand(),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            spacing: 12,
            children: [
              AppIcon(project: project, size: 44),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.name,
                      style: context.text.bodyMedium!.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    Text(
                      project.packageId,
                      style: context.text.bodyMedium!.copyWith(
                        fontSize: 14,
                        height: 1.3,
                        color: context.tokens.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Section(
          label: 'Project',
          child: Column(
            spacing: 4,
            children: [
              for (var i = 0; i < _links.length; i += columns)
                Row(
                  spacing: 4,
                  children: [
                    for (final (label, path) in _links.skip(i).take(columns))
                      Expanded(child: _link(context, label, path)),
                  ],
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _link(BuildContext context, String label, String path) {
    final t = context.tokens;
    final active = path == route;
    return Selectable(
      selected: active,
      child: TextButton(
        onPressed: () => context.go(path),
        style: t
            .plainLink(
              context.text.bodyMedium!.copyWith(
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              ),
              active ? t.violetDark : t.inkSoft,
            )
            .copyWith(
              alignment: Alignment.centerLeft,
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 12),
              ),
              backgroundColor: WidgetStatePropertyAll(
                active ? t.navActive : null,
              ),
            ),
        child: Text(label),
      ),
    );
  }
}

class _StoreTabs extends StatelessWidget {
  const _StoreTabs({required this.labels, required this.selected});

  final Map<Store, String> labels;
  final Store selected;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.lavenderTint,
        borderRadius: BorderRadius.circular(t.controlRadius),
      ),
      child: Wrap(
        children: [
          for (final MapEntry(key: store, value: label) in labels.entries)
            Selectable(
              selected: store == selected,
              child: TextButton(
                onPressed: () => context.read<StoreCubit>().pick(store),
                style: t
                    .plainLink(
                      context.text.bodyMedium!.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      t.violetDark,
                    )
                    .copyWith(
                      padding: const WidgetStatePropertyAll(
                        EdgeInsets.symmetric(horizontal: 20),
                      ),
                      backgroundColor: WidgetStatePropertyAll(
                        store == selected ? t.surface : null,
                      ),
                    ),
                child: Text(label),
              ),
            ),
        ],
      ),
    );
  }
}
