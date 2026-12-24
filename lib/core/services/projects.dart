import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/app_project.dart';
import 'project_repository.dart';

final projectsProvider = NotifierProvider<ProjectsNotifier, List<AppProject>>(
  ProjectsNotifier.new,
);

final projectProvider = Provider.family<AppProject?, String>(
  (ref, id) => ref.watch(projectsProvider).where((p) => p.id == id).firstOrNull,
);

/// True after a save failed, so the shell can warn that work is not stored.
final saveFailedProvider = NotifierProvider<SaveFailedNotifier, bool>(
  SaveFailedNotifier.new,
);

class SaveFailedNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void set(bool failed) => state = failed;
}

class ProjectsNotifier extends Notifier<List<AppProject>> {
  @override
  List<AppProject> build() => ref.watch(projectRepositoryProvider).load();

  void add(AppProject project) => _commit([...state, project]);

  void edit(String id, AppProject Function(AppProject) change) =>
      _commit([for (final p in state) p.id == id ? change(p) : p]);

  void delete(String id) => _commit([
    for (final p in state)
      if (p.id != id) p,
  ]);

  void setTask(String id, String taskId, bool done) => edit(
    id,
    (p) => p.copyWith(
      doneTasks: done
          ? {...p.doneTasks, taskId}
          : p.doneTasks.difference({taskId}),
    ),
  );

  // State moves first so fast typing never loses an edit; a failed write
  // raises saveFailedProvider.
  void _commit(List<AppProject> next) {
    state = next;
    unawaited(_save(next));
  }

  Future<void> _save(List<AppProject> next) async {
    var failed = false;
    try {
      await ref.read(projectRepositoryProvider).save(next);
    } catch (_) {
      failed = true;
    }
    if (ref.mounted) ref.read(saveFailedProvider.notifier).set(failed);
  }
}
