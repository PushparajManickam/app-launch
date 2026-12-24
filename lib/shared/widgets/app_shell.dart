import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/projects.dart';
import '../../core/theme/app_theme.dart';
import '../models/app_project.dart';

class ThemeToggle extends ConsumerWidget {
  const ThemeToggle({super.key, this.color});
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      color: color,
      tooltip: dark ? 'Use light mode' : 'Use dark mode',
      icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
      onPressed: () => ref
          .read(themeModeProvider.notifier)
          .set(dark ? ThemeMode.light : ThemeMode.dark),
    );
  }
}

/// Wordmark: three stacked bars that count down to one.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.color});
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? Theme.of(context).colorScheme.onSurface;
    return InkWell(
      onTap: () => context.go('/'),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final w in const [22.0, 15.0, 8.0])
                  Container(
                    width: w,
                    height: 5,
                    margin: const EdgeInsets.symmetric(vertical: 1.5),
                    color: w == 8 ? Palette.marigold : ink,
                  ),
              ],
            ),
            const SizedBox(width: 10),
            Text(
              'AppLaunch',
              style: Theme.of(context).textTheme.titleLarge!
                  .copyWith(color: ink),
            ),
          ],
        ),
      ),
    );
  }
}

typedef ProjectSection = ({String path, String label, IconData icon});

/// Navigation frame for everything inside a project.
class ProjectShell extends ConsumerWidget {
  const ProjectShell({
    super.key,
    required this.project,
    required this.section,
    required this.child,
  });
  final AppProject project;
  final String section;
  final Widget child;

  static List<ProjectSection> sectionsFor(AppProject p) => [
    (path: '', label: 'Release readiness', icon: Icons.checklist),
    (path: 'icon', label: 'Icon studio', icon: Icons.apps),
    (path: 'screenshots', label: 'Screenshot studio', icon: Icons.phone_iphone),
    (path: 'validator', label: 'Asset validator', icon: Icons.rule),
    if (p.targets(AppPlatform.android))
      (path: 'android', label: 'Android release', icon: Icons.android),
    if (p.targets(AppPlatform.ios))
      (path: 'ios', label: 'iOS release', icon: Icons.apple),
    (
      path: 'listing',
      label: 'Store publishing',
      icon: Icons.storefront_outlined,
    ),
    (path: 'assistant', label: 'Assistant', icon: Icons.help_outline),
    (path: 'edit', label: 'App details', icon: Icons.tune),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1000;
    final phone = width < 600;
    final nav = _Nav(project: project, section: section, compact: !wide);
    return Scaffold(
      appBar: phone
          ? AppBar(
              title: Text(
                project.name,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              backgroundColor: Theme.of(context).colorScheme.surface,
              actions: const [ThemeToggle(), SizedBox(width: 8)],
            )
          : null,
      drawer: phone
          ? Drawer(
              child: SafeArea(
                child: _Nav(project: project, section: section, compact: false),
              ),
            )
          : null,
      body: Column(
        children: [
          if (ref.watch(saveFailedProvider))
            MaterialBanner(
              content: const Text(
                'Your last change is not saved. Browser storage is full or '
                'blocked. Free some space, then edit anything to try again.',
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      ref.read(saveFailedProvider.notifier).set(false),
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!phone)
                  Material(
                    color: Theme.of(context).colorScheme.surface,
                    child: SizedBox(width: wide ? 248 : 72, child: nav),
                  ),
                if (!phone) const VerticalDivider(),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Nav extends StatelessWidget {
  const _Nav({
    required this.project,
    required this.section,
    required this.compact,
  });
  final AppProject project;
  final String section;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      children: [
        if (!compact) ...[
          const Align(alignment: Alignment.centerLeft, child: Wordmark()),
          const SizedBox(height: 16),
        ],
        _item(context, Icons.arrow_back, 'All projects', '/projects', false),
        if (!compact)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 20, 12, 8),
            child: Text(project.name, style: theme.textTheme.titleLarge),
          )
        else
          const Divider(height: 24),
        for (final s in ProjectShell.sectionsFor(project))
          _item(
            context,
            s.icon,
            s.label,
            '/projects/${project.id}${s.path.isEmpty ? '' : '/${s.path}'}',
            s.path == section,
          ),
        const SizedBox(height: 16),
        const Align(alignment: Alignment.centerLeft, child: ThemeToggle()),
      ],
    );
  }

  Widget _item(
    BuildContext context,
    IconData icon,
    String label,
    String path,
    bool selected,
  ) {
    final scheme = Theme.of(context).colorScheme;
    void go() {
      Scaffold.maybeOf(context)?.closeDrawer();
      context.go(path);
    }

    final color = selected ? scheme.onPrimaryContainer : scheme.onSurface;
    if (compact) {
      return Semantics(
        selected: selected,
        child: IconButton(
          tooltip: label,
          onPressed: go,
          color: color,
          style: IconButton.styleFrom(
            backgroundColor: selected ? scheme.primaryContainer : null,
            minimumSize: const Size(48, 48),
          ),
          icon: Icon(icon),
        ),
      );
    }
    return ListTile(
      dense: true,
      selected: selected,
      selectedTileColor: scheme.primaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      leading: Icon(icon, size: 20, color: color),
      title: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall!.copyWith(color: color),
      ),
      onTap: go,
    );
  }
}
