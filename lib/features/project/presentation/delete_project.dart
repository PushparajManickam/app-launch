import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/browser/browser.dart';
import '../../../core/widgets/confirm.dart';
import '../../logo/presentation/symbol_cubit.dart';
import '../domain/project.dart';
import 'project_cubit.dart';

/// Asks first, then deletes [project] and its pictures. True if it is gone.
Future<bool> deleteProject(BuildContext context, Project project) async {
  final sure = await confirm(
    context,
    title: 'Delete ${project.name}?',
    message:
        'This removes the project and its pictures from this browser. '
        'You cannot undo it.',
    keep: 'Keep project',
    goAhead: 'Delete project',
  );
  if (!sure || !context.mounted) return false;
  final cubit = context.read<ProjectCubit>();
  final symbols = context.read<SymbolCubit>();
  final browser = context.read<Browser>();
  final messenger = ScaffoldMessenger.of(context);
  final keys = (cubit.byId(project.id) ?? project).pictureKeys;
  try {
    if (await cubit.isOnly(project.id)) {
      // Also clears pictures that no project uses any more.
      await browser.deleteImages().catchError((Object error) {
        // A browser that never stored a picture has none to leave behind.
        if (keys.isNotEmpty) throw error;
      });
    } else {
      for (final key in keys) {
        await browser.deleteImage(key);
      }
    }
    symbols.forget(project);
    await cubit.delete(project.id);
    return true;
  } on Object {
    if (messenger.mounted) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('The project could not be deleted. Try again.'),
        ),
      );
    }
    return false;
  }
}
