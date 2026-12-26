import 'dart:async';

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
import 'delete_project.dart';
import 'project_cubit.dart';

/// Lists the projects in this browser, to open, add or delete one.
class ProjectsPage extends StatefulWidget {
  const ProjectsPage({super.key});

  @override
  State<ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<ProjectsPage> {
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final cubit = context.watch<ProjectCubit>();
    final projects = cubit.projects;
    final side = context.fluid(0.06, 20, 96);
    return Scaffold(
      body: SingleChildScrollView(
        primary: true,
        padding: EdgeInsets.fromLTRB(side, 32, side, 48),
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 28,
              children: [
                const Brand(),
                PageHeading(
                  'Your projects',
                  style: t.heading(40, weight: FontWeight.w700, height: 1.05),
                ),
                for (final project in projects)
                  _row(project, isOpen: project.id == cubit.state?.id),
                FilledButton(
                  onPressed: () => context.go(Routes.newProject),
                  child: const Text('New project'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(Project project, {required bool isOpen}) {
    final t = context.tokens;
    final muted = context.text.bodyMedium!.copyWith(color: t.muted);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Heading(project.name, level: 2, style: t.heading(22, height: 1.2)),
        Text(project.packageId, style: muted),
        Text(
          [
            for (final store in Store.values)
              if (project.stores.contains(store)) store.label,
            if (isOpen) 'opened last',
          ].join(', '),
          style: muted,
        ),
      ],
    );
    final buttons = Wrap(
      spacing: 20,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Selectable(
          label: project.name,
          child: FilledButton(
            onPressed: () {
              context.read<ProjectCubit>().open(project.id);
              context.go(Routes.overview);
            },
            style: context.smallButton,
            child: const Text('Open'),
          ),
        ),
        Selectable(
          label: project.name,
          child: TextButton(
            onPressed: () => unawaited(_delete(project)),
            child: const Text('Delete'),
          ),
        ),
      ],
    );
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: isOpen ? t.violet : t.line, width: 2),
        borderRadius: BorderRadius.circular(t.cardRadius),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final about = Row(
            spacing: 16,
            children: [
              AppIcon(project: project, size: 64),
              Expanded(child: words),
            ],
          );
          return box.maxWidth < context.scaled(520)
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 16,
                  children: [about, buttons],
                )
              : Row(
                  spacing: 24,
                  children: [
                    Expanded(child: about),
                    buttons,
                  ],
                );
        },
      ),
    );
  }

  Future<void> _delete(Project project) async {
    if (!await deleteProject(context, project) || !mounted) return;
    if (context.read<ProjectCubit>().state == null) {
      context.go(Routes.landing);
    } else {
      // The open project may be the same as before.
      setState(() {});
    }
  }
}
