import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/projects.dart';
import '../../core/services/readiness.dart';
import '../../shared/models/app_project.dart';
import '../../shared/models/icon_design.dart';
import '../../shared/widgets/app_shell.dart';
import '../../shared/widgets/common.dart';
import '../branding/icon_painter.dart';

class ProjectsPage extends ConsumerWidget {
  const ProjectsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projects = ref.watch(projectsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Wordmark(),
        backgroundColor: Theme.of(context).colorScheme.surface,
        actions: const [ThemeToggle(), SizedBox(width: 12)],
      ),
      body: PageBody(
        title: 'Your apps',
        intro: projects.isEmpty
            ? 'Add your first app. You get a release plan with commands and '
                  'files filled in for it.'
            : 'Projects are saved in this browser only. Clearing site data '
                  'removes them.',
        actions: [
          FilledButton.icon(
            onPressed: () => context.go('/projects/new'),
            icon: const Icon(Icons.add, size: 20),
            label: const Text('Start a project'),
          ),
        ],
        children: [
          for (final p in projects)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _ProjectRow(project: p),
            ),
        ],
      ),
    );
  }
}

class _ProjectRow extends ConsumerWidget {
  const _ProjectRow({required this.project});
  final AppProject project;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${project.name}?'),
        content: const Text(
          'This removes its checklist, store text and icon '
          'from this browser. You cannot undo it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      ref.read(projectsProvider.notifier).delete(project.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Panel(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () => context.go('/projects/${project.id}'),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              IconPreview(
                design: project.icon ?? IconDesign.forName(project.name),
                size: 56,
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(project.name, style: text.titleLarge),
                    for (final platform in AppPlatform.values)
                      if (project.targets(platform))
                        Text(
                          '${platform.store}: '
                          '${Readiness(project, platform).headline}',
                          style: text.bodyMedium,
                        ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete ${project.name}',
                onPressed: () => _delete(context, ref),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
