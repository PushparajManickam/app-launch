import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/readiness.dart';
import '../../shared/models/app_project.dart';
import '../../shared/models/release_task.dart';
import '../../shared/widgets/common.dart';

class ReadinessPage extends StatelessWidget {
  const ReadinessPage({super.key, required this.project});
  final AppProject project;

  @override
  Widget build(BuildContext context) {
    final platforms = AppPlatform.values.where(project.targets).toList();
    return PageBody(
      title: project.name,
      intro:
          'Version ${project.version}, build ${project.buildNumber}. Work '
          'through what is left for each store.',
      children: [
        if (platforms.length == 2)
          TwoPane(
            first: _StorePanel(Readiness(project, platforms[0])),
            second: _StorePanel(Readiness(project, platforms[1])),
          )
        else
          _StorePanel(Readiness(project, platforms.first)),
      ],
    );
  }
}

class _StorePanel extends StatelessWidget {
  const _StorePanel(this.readiness);
  final Readiness readiness;

  /// Where a task can be completed: its own tool, or its checklist page.
  String _path(ReleaseTask task) {
    final project = readiness.project;
    final phase = phasesFor(readiness.platform)
        .firstWhere((p) => p.tasks.contains(task));
    final section = task.auto != null
        ? task.section!
        : phase.publishing
        ? 'listing'
        : readiness.platform.name;
    return '/projects/${project.id}/$section';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final r = readiness;
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(r.platform.store, style: text.titleMedium),
                const SizedBox(height: 4),
                Text(r.headline, style: text.displaySmall),
                const SizedBox(height: 20),
                CountdownStrip(done: r.done, total: r.required.length),
                const SizedBox(height: 24),
                for (final phase in phasesFor(r.platform))
                  _phaseLine(text, phase),
              ],
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 4),
            child: Text(
              r.isReady ? 'Nothing left to do' : 'Do these next',
              style: text.titleLarge,
            ),
          ),
          if (r.isReady)
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 4, 24, 24),
              child: Text(
                'Every required task is done. Submit the build from '
                'the store’s console.',
              ),
            ),
          for (final task in r.remaining.take(4))
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(task.title, style: text.bodyLarge),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go(_path(task)),
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _phaseLine(TextTheme text, ReleasePhase phase) {
    final tasks = phase.tasks.where((t) => !t.optional);
    final done = tasks.where((t) => t.isDone(readiness.project)).length;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(phase.title, style: text.bodyMedium)),
          Text('$done of ${tasks.length}', style: text.titleSmall),
        ],
      ),
    );
  }
}
