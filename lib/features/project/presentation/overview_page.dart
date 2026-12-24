import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/widgets/hero_scaffold.dart';
import 'project_cubit.dart';

/// Shows the saved project until the dashboard arrives in phase 3.
class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final project = context.watch<ProjectCubit>().state;
    // Null for one frame after a delete, before the landing page opens.
    if (project == null) return const Scaffold();
    final stores = [for (final store in project.stores) store.label];
    return HeroScaffold(
      headline: project.name,
      message:
          '${project.packageId}\n'
          'Publishing to ${stores.join(' and ')}. '
          'Saved in this browser. The dashboard is still being built.',
      action: Wrap(
        spacing: 24,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton(
            onPressed: () => context.go(Routes.setup),
            child: const Text('Edit project'),
          ),
          TextButton(
            onPressed: () => _delete(context, project.name),
            child: const Text('Delete project'),
          ),
        ],
      ),
    );
  }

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
      await context.read<ProjectCubit>().delete();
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
