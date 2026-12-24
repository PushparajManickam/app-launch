import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/store_limits.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/heading.dart';
import '../../../core/widgets/progress_cell.dart';
import '../../../core/widgets/selectable.dart';
import '../../checklist/domain/listing_items.dart';
import '../../logo/presentation/app_icon.dart';
import '../../logo/presentation/symbol_cubit.dart';
import '../../project/domain/project.dart';
import '../../project/presentation/project_cubit.dart';
import '../../project/presentation/workspace_page.dart';
import '../domain/readiness.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) => WorkspacePage(
    route: Routes.overview,
    titleSize: context.fluid(0.034, 32, 46),
    storeLabels: {for (final store in Store.values) store: store.label},
    title: (project, store) => switch (Readiness(project, store).left) {
      0 => 'Ready for ${store.inSentence}',
      1 => '1 check left for ${store.inSentence}',
      final left => '$left checks left for ${store.inSentence}',
    },
    summary: (project, store) {
      final readiness = Readiness(project, store);
      return '${readiness.done} of ${readiness.total} done.';
    },
    content: (project, store) {
      final readiness = Readiness(project, store);
      final tasks = _Tasks(readiness.tasks);
      final preview = _Preview(project: project, store: store);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 32,
        children: [
          _Stages(readiness.stages),
          LayoutBuilder(
            builder: (context, box) => box.maxWidth < 668
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 40,
                    children: [tasks, preview],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 48,
                    children: [
                      Expanded(flex: 3, child: tasks),
                      Expanded(flex: 2, child: preview),
                    ],
                  ),
          ),
          Wrap(
            spacing: 28,
            children: [
              TextButton(
                onPressed: () => context.go(Routes.setup),
                child: const Text('Edit project'),
              ),
              TextButton(
                onPressed: () => _delete(context, project.name),
                child: const Text('Delete project'),
              ),
            ],
          ),
        ],
      );
    },
  );

  Future<void> _delete(BuildContext context, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete $name?'),
        content: const Text(
          'This removes the project from this browser. You cannot undo it.',
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        actionsOverflowButtonSpacing: 12,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep project'),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete project'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      final project = context.read<ProjectCubit>();
      final hasSymbol = project.state?.logo.hasSymbol ?? false;
      await context.read<SymbolCubit>().clear().catchError((Object error) {
        // A browser that never stored a picture has none to leave behind.
        if (hasSymbol) throw error;
      });
      await project.delete();
      if (context.mounted) context.go(Routes.landing);
    } on Object {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The project could not be deleted. Try again.'),
        ),
      );
    }
  }
}

class _Stages extends StatelessWidget {
  const _Stages(this.stages);

  final List<Stage> stages;

  static const _gap = 28.0;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(context.fluid(0.026, 20, 36)),
    decoration: BoxDecoration(
      color: context.tokens.lavender,
      borderRadius: BorderRadius.circular(context.tokens.panelRadius),
    ),
    child: LayoutBuilder(
      builder: (context, box) {
        final columns = ((box.maxWidth + _gap) / (190 + _gap)).floor().clamp(
          1,
          4,
        );
        return Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final stage in stages)
              SizedBox(
                // Rounded down so that the last column never wraps.
                width: ((box.maxWidth - _gap * (columns - 1)) / columns)
                    .floorToDouble(),
                child: _StageLink(stage),
              ),
          ],
        );
      },
    ),
  );
}

class _StageLink extends StatelessWidget {
  const _StageLink(this.stage);

  final Stage stage;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final (name, route) = switch (stage.name) {
      StageName.brand => ('Brand', Routes.logo),
      StageName.build => ('Build', Routes.release),
      StageName.validate => ('Validate', Routes.validator),
      StageName.publish => ('Publish', Routes.checklist),
    };
    return TextButton(
      onPressed: () => context.go(route),
      style: t.plainLink(context.text.bodyMedium!, t.inkSoft),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(child: Text(name, style: context.text.headlineSmall)),
              Text(
                '${stage.done} of ${stage.total}',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ],
          ),
          Row(
            spacing: 5,
            children: [
              for (var i = 0; i < stage.total; i++)
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 30),
                    child: ProgressCell(done: i < stage.done, radius: 8),
                  ),
                ),
            ],
          ),
          Text(stage.note),
        ],
      ),
    );
  }
}

class _Tasks extends StatelessWidget {
  const _Tasks(this.tasks);

  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final waiting = tasks.length - 3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Heading('Do these next', level: 2, style: t.heading(26, height: 1.5)),
        const SizedBox(height: 8),
        for (final task in tasks.take(3))
          Container(
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: t.lavender)),
            ),
            child: LayoutBuilder(
              builder: (context, box) {
                final words = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: context.text.bodyLarge!.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      task.why,
                      style: context.text.bodyMedium!.copyWith(color: t.muted),
                    ),
                  ],
                );
                final button = _action(context, task);
                return box.maxWidth < 400
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 8,
                        children: [words, button],
                      )
                    : Row(
                        spacing: 24,
                        children: [
                          Expanded(child: words),
                          button,
                        ],
                      );
              },
            ),
          ),
        const SizedBox(height: 18),
        Text(
          tasks.isEmpty
              ? 'All done here. The screenshot checks need the screenshot '
                    'studio, which is still being built.'
              : waiting > 0
              ? '$waiting more ${waiting == 1 ? 'is' : 'are'} waiting '
                    'after these.'
              : 'These are the last ones.',
          style: context.text.bodyMedium!.copyWith(color: t.muted),
        ),
      ],
    );
  }

  Widget _action(BuildContext context, Task task) {
    final t = context.tokens;
    final (label, location) = switch (task.stage) {
      StageName.brand => ('Open logo studio', Routes.logo),
      StageName.build => ('Show steps', '${Routes.release}?step=${task.step}'),
      StageName.validate => ('Open validator', Routes.validator),
      StageName.publish => ('Open checklist', Routes.checklist),
    };
    return Selectable(
      label: task.title,
      child: TextButton(
        onPressed: () => context.go(location),
        style: t
            .plainLink(
              context.text.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
              t.violet,
            )
            .copyWith(
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 18),
              ),
              backgroundColor: WidgetStatePropertyAll(t.lavenderTint),
            ),
        child: Text(label),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.project, required this.store});

  final Project project;
  final Store store;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final (field, tagline, limit) = switch (store) {
      Store.googlePlay => (
        'Short description',
        project.shortDescription,
        PlayLimits.shortDescription.value,
      ),
      Store.appStore => (
        'Subtitle',
        project.subtitle,
        AppStoreLimits.subtitle.value,
      ),
    };
    final muted = context.text.bodyMedium!.copyWith(color: t.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Heading('Listing preview', level: 2, style: t.heading(26, height: 1.5)),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            border: Border.all(color: t.line),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 18,
            children: [
              Row(
                spacing: 16,
                children: [
                  AppIcon(project: project, size: 76),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(project.name, style: t.heading(22, height: 1.2)),
                        Text(
                          tagline.trim().isEmpty
                              ? 'Add this text in the checklist.'
                              : tagline,
                          style: muted,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Row(
                spacing: 10,
                children: [
                  for (var i = 0; i < 3; i++)
                    Expanded(
                      child: AspectRatio(
                        aspectRatio: 9 / 16,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: t.lavenderPale,
                            border: Border.all(color: t.lavenderStrong),
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Text('No screenshots yet', style: muted),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                children: [
                  Text(field, style: muted),
                  Text(
                    '${characterCount(tagline)} of $limit characters',
                    style: muted,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
