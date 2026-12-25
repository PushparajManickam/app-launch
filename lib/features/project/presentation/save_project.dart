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
  Future<bool> saveProject(Project project) async {
    try {
      await read<ProjectCubit>().save(project);
      return true;
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(this).showSnackBar(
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
}
