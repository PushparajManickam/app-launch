import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/heading.dart';
import '../../../core/widgets/selectable.dart';
import '../../logo/presentation/app_icon.dart';
import '../domain/project.dart';
import 'project_cubit.dart';
import 'store_cubit.dart';

/// The frame of every /app/ screen: side menu, title, store switch, content.
class WorkspacePage extends StatelessWidget {
  const WorkspacePage({
    super.key,
    required this.route,
    required this.title,
    required this.summary,
    required this.content,
    this.titleSize = 40,
    this.storeLabels,
    this.action,
  });

  final String route;
  final String Function(Project project, Store store) title;
  final String Function(Project project, Store store) summary;
  final Widget Function(Project project, Store store) content;
  final double titleSize;

  /// Shows the store switch, with these names.
  final Map<Store, String>? storeLabels;

  /// The page's main button, in the place of the store switch.
  final Widget Function(Project project, Store store)? action;

  @override
  Widget build(BuildContext context) {
    final project = context.watch<ProjectCubit>().state;
    final store = context.watch<StoreCubit>().state;
    // Null for one frame after a delete, before the landing page opens.
    if (project == null) return const Scaffold();

    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Heading(
          title(project, store),
          level: 1,
          style: context.tokens.heading(
            titleSize,
            weight: FontWeight.w700,
            height: 1.05,
          ),
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            summary(project, store),
            style: context.text.bodyLarge!.copyWith(
              fontSize: 18,
              color: context.tokens.muted,
            ),
          ),
        ),
      ],
    );
    final labels = storeLabels;
    final aside = labels != null && project.stores.length > 1
        ? _StoreTabs(labels: labels, selected: store)
        : action?.call(project, store);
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
          spacing: 32,
          children: [
            if (aside == null)
              heading
            else if (box.maxWidth < 580)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [heading, aside],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 32,
                children: [
                  Expanded(child: heading),
                  aside,
                ],
              ),
            content(project, store),
          ],
        ),
      ),
    );

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 792;
          final menu = _SideNav(
            project: project,
            route: route,
            columns: wide ? 1 : 2,
          );
          return wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ColoredBox(
                      color: context.tokens.lavenderPale,
                      child: SizedBox(
                        width: 232,
                        child: SingleChildScrollView(child: menu),
                      ),
                    ),
                    Expanded(child: SingleChildScrollView(child: main)),
                  ],
                )
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ColoredBox(
                        color: context.tokens.lavenderPale,
                        child: menu,
                      ),
                      main,
                    ],
                  ),
                );
        },
      ),
    );
  }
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
        Semantics(
          container: true,
          explicitChildNodes: true,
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final MapEntry(key: store, value: label) in labels.entries)
            Flexible(
              child: Selectable(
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
            ),
        ],
      ),
    );
  }
}
