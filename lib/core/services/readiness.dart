import '../../features/android_release/android_catalog.dart';
import '../../features/ios_release/ios_catalog.dart';
import '../../shared/models/app_project.dart';
import '../../shared/models/release_task.dart';

List<ReleasePhase> phasesFor(AppPlatform platform) => switch (platform) {
  AppPlatform.android => androidPhases,
  AppPlatform.ios => iosPhases,
};

/// How close one app is to being submitted to one store. Derived on demand.
class Readiness {
  Readiness(this.project, this.platform);
  final AppProject project;
  final AppPlatform platform;

  late final List<ReleaseTask> required = [
    for (final phase in phasesFor(platform))
      ...phase.tasks.where((t) => !t.optional),
  ];
  late final List<ReleaseTask> remaining = required
      .where((t) => !t.isDone(project))
      .toList();

  int get done => required.length - remaining.length;
  bool get isReady => remaining.isEmpty;

  String get headline => switch (remaining.length) {
    0 => 'Ready to submit',
    1 => '1 task left',
    final n => '$n tasks left',
  };
}
