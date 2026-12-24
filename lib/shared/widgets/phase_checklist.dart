import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/projects.dart';
import '../models/app_project.dart';
import '../models/release_task.dart';
import 'common.dart';

/// The ordered tasks of one release phase.
class PhaseChecklist extends StatelessWidget {
  const PhaseChecklist({super.key, required this.project, required this.phase});
  final AppProject project;
  final ReleasePhase phase;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final done = phase.tasks.where((t) => t.isDone(project)).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(phase.title, style: text.headlineSmall),
                ),
              ),
              Text('$done of ${phase.tasks.length}', style: text.labelMedium),
            ],
          ),
          const SizedBox(height: 12),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, task) in phase.tasks.indexed) ...[
                  if (i > 0) const Divider(),
                  _TaskTile(project: project, task: task),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskTile extends ConsumerWidget {
  const _TaskTile({required this.project, required this.task});
  final AppProject project;
  final ReleaseTask task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final done = task.isDone(project);
    final projectId = project.id;
    return ExpansionTile(
      key: PageStorageKey('$projectId/${task.id}'),
      shape: const Border(),
      collapsedShape: const Border(),
      controlAffinity: ListTileControlAffinity.trailing,
      tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      childrenPadding: const EdgeInsets.fromLTRB(60, 0, 20, 20),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      leading: task.auto == null
          ? Checkbox(
              value: done,
              semanticLabel: 'Done: ${task.title}',
              onChanged: (v) => ref
                  .read(projectsProvider.notifier)
                  .setTask(projectId, task.id, v ?? false),
            )
          : SizedBox(
              width: 40,
              child: Icon(
                done ? Icons.check_circle : Icons.pending_outlined,
                color: done ? scheme.primary : scheme.error,
                semanticLabel: done ? 'Checked: passes' : 'Checked: not yet',
              ),
            ),
      title: Text(
        task.title,
        style: theme.textTheme.titleMedium!.copyWith(
          color: done ? scheme.onSurfaceVariant : scheme.onSurface,
        ),
      ),
      subtitle: switch (task) {
        ReleaseTask(optional: true) => const Text('Optional'),
        ReleaseTask(auto: != null) when !done => const Text(
          'AppLaunch checks this for you',
        ),
        _ => null,
      },
      children: [
        Text(task.detail),
        if (task.code case final code?) ...[
          const SizedBox(height: 14),
          CodeBlock(code(project)),
        ],
        if (task.section != null || task.link != null) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              if (task.section case final section?)
                FilledButton(
                  onPressed: () => context.go('/projects/$projectId/$section'),
                  child: Text(task.sectionLabel ?? 'Open'),
                ),
              if (task.link case final link?)
                OutlinedButton.icon(
                  onPressed: () => openLink(context, link),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: Text(task.linkLabel ?? 'Open link'),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
