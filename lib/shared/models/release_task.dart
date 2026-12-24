import 'app_project.dart';

/// One thing to do before release. Tasks with [auto] are checked from project
/// data; the rest are ticked by hand.
class ReleaseTask {
  const ReleaseTask(
    this.id,
    this.title,
    this.detail, {
    this.code,
    this.link,
    this.linkLabel,
    this.optional = false,
    this.auto,
    this.section,
    this.sectionLabel,
  });

  final String id;
  final String title;
  final String detail;

  /// Command or file contents, filled in for the project.
  final String Function(AppProject)? code;
  final String? link;
  final String? linkLabel;
  final bool optional;
  final bool Function(AppProject)? auto;

  /// Project section that completes this task, for example `icon`.
  final String? section;
  final String? sectionLabel;

  bool isDone(AppProject project) =>
      auto?.call(project) ?? project.doneTasks.contains(id);
}

class ReleasePhase {
  const ReleasePhase(this.title, this.tasks, {this.publishing = false});
  final String title;
  final List<ReleaseTask> tasks;

  /// Publishing phases live on the Store publishing page.
  final bool publishing;
}
