import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/project_store.dart';
import '../domain/project.dart';

/// The saved project, or null before setup.
class ProjectCubit extends Cubit<Project?> {
  ProjectCubit(this._store, super.initial);

  static Future<ProjectCubit> restore(ProjectStore store) async =>
      ProjectCubit(store, await store.load());

  final ProjectStore _store;

  /// Shows the change only once it is stored. Throws if it cannot be.
  Future<void> save(Project project) async {
    await _store.save(project);
    emit(project);
  }

  Future<void> delete() async {
    await _store.delete();
    emit(null);
  }
}
