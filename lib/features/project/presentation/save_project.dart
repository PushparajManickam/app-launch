import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/project.dart';
import 'project_cubit.dart';

extension SaveProject on BuildContext {
  /// Applies [change] to the newest project, for work that took a while.
  Future<bool> updateProject(Project Function(Project project) change) async {
    final project = read<ProjectCubit>().state;
    return project != null && await saveProject(change(project));
  }

  /// Saves [project], or tells the user why it could not and returns false.
  Future<bool> saveProject(Project project) =>
      saveOrTell(read(), ScaffoldMessenger.of(this), project);
}

/// The same for work that goes on after its page has closed.
Future<bool> saveOrTell(
  ProjectCubit cubit,
  ScaffoldMessengerState messenger,
  Project project,
) async {
  try {
    await cubit.save(project);
    return true;
  } on Object {
    if (messenger.mounted) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'The project could not be saved. Allow this site to store data '
            'in your browser, then try again.',
          ),
        ),
      );
    }
    return false;
  }
}
