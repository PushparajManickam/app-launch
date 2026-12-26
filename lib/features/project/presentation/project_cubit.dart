import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/project_store.dart';
import '../domain/project.dart';

/// The open project. Null only while there are no projects at all.
class ProjectCubit extends Cubit<Project?> {
  ProjectCubit._(this._store, this._projects, super.open);

  static Future<ProjectCubit> restore(ProjectStore store) async {
    final projects = await store.loadAll();
    final openId = store.openId;
    return ProjectCubit._(
      store,
      projects,
      projects.where((project) => project.id == openId).firstOrNull ??
          projects.firstOrNull,
    );
  }

  final ProjectStore _store;
  List<Project> _projects;

  /// All projects, the oldest first.
  List<Project> get projects => List.unmodifiable(_projects);

  /// The newest state of a project, or null if it was deleted.
  Project? byId(String id) =>
      _projects.where((project) => project.id == id).firstOrNull;

  Future<bool> isOnly(String id) => _store.isOnly(id);

  /// Shows the change only once it is stored. Throws if it cannot be.
  ///
  /// A project that is new also opens. Another one that is not open stays in
  /// the background.
  Future<void> save(Project project) async {
    final isNew = byId(project.id) == null;
    await _store.save(project);
    _projects = isNew
        ? [..._projects, project]
        : [
            for (final other in _projects)
              other.id == project.id ? project : other,
          ];
    if (isNew) {
      open(project.id);
    } else if (project.id == state?.id) {
      emit(project);
    }
  }

  void open(String id) {
    final project = byId(id);
    if (project == null) return;
    emit(project);
    // If this fails, the app only opens another project next time.
    unawaited(_store.rememberOpen(id).catchError((Object _) {}));
  }

  /// Deletes one project. If it was open, another one opens.
  Future<void> delete(String id) async {
    await _store.delete(id);
    _projects = [
      for (final project in _projects)
        if (project.id != id) project,
    ];
    if (state?.id != id) return;
    if (_projects.isEmpty) {
      emit(null);
    } else {
      open(_projects.last.id);
    }
  }
}
