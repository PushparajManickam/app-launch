import '../../checklist/domain/listing_items.dart';
import '../../project/domain/image_facts.dart';
import '../../project/domain/project.dart';
import '../../release/domain/release_steps.dart';
import '../../validator/domain/asset_checks.dart';
import '../../validator/domain/image_rules.dart';

enum StageName { brand, build, validate, publish }

typedef Stage = ({StageName name, int done, int total, String note});

/// Something the user can do now. [step] is set for release steps.
typedef Task = ({StageName stage, String title, String why, String? step});

/// How far [project] is from review in one store.
class Readiness {
  Readiness(Project project, Store store) {
    final steps = releaseSteps(store, project);
    final items = listingItems(store, project);
    final stepsLeft = steps.where((s) => !project.done.contains(s.id)).toList();
    final itemsLeft = items.where((i) => !i.isDone(project)).toList();
    final checks = assetChecks(store, project);
    final failing = checks.where((c) => c.fix != null).toList();

    stages = [
      (
        name: StageName.brand,
        // The five files of the icon set are always exported together.
        done: project.iconsExported ? 5 : 0,
        total: 5,
        note: project.iconsExported
            ? 'All 5 files exported'
            : 'Next: export the icon set',
      ),
      (
        name: StageName.build,
        done: steps.length - stepsLeft.length,
        total: steps.length,
        note: stepsLeft.isEmpty
            ? 'All steps done'
            : stepsLeft.length == steps.length &&
                  !project.ready.contains(Ready.code)
            ? 'Finish the app code first'
            : nextUp(stepsLeft.first.title),
      ),
      (
        name: StageName.validate,
        done: checks.length - failing.length,
        total: checks.length,
        note: failing.isEmpty
            ? 'All checks passed'
            : nextUp(failing.first.asset),
      ),
      (
        name: StageName.publish,
        done: items.length - itemsLeft.length,
        total: items.length,
        note: itemsLeft.isEmpty
            ? 'Listing complete'
            : nextUp(itemsLeft.first.title),
      ),
    ];
    tasks = [
      if (!project.iconsExported)
        (
          stage: StageName.brand,
          title: 'Export the icon set',
          why: 'It makes the five icon files that the stores and Android need.',
          step: null,
        ),
      for (final step in stepsLeft)
        (
          stage: StageName.build,
          title: step.title,
          why: step.why,
          step: step.id,
        ),
      for (final kind in ImageKind.values)
        if (kind.store == store) ?_imageTask(project, kind),
      for (final item in itemsLeft)
        (
          stage: StageName.publish,
          title: item.title,
          why: project.ready.contains(item.ready)
              ? 'You said you have this ready. ${item.problem ?? item.help}'
              : item.problem ?? item.help,
          step: null,
        ),
    ];
  }

  static Task? _imageTask(Project project, ImageKind kind) {
    final image = project.images[kind];
    // Exporting the icon set also checks the icons.
    if (image == null && kind != ImageKind.featureGraphic) return null;
    if (image != null && kind.fixes(image).isEmpty) return null;
    return (
      stage: StageName.validate,
      title: 'Check the ${kind.label}',
      why: image == null
          ? '${kind.store.label} needs one at ${kind.sizeText} px.'
          : kind.fixes(image).join(' '),
      step: null,
    );
  }

  late final List<Stage> stages;
  late final List<Task> tasks;

  int get done => stages.fold(0, (sum, stage) => sum + stage.done);
  int get total => stages.fold(0, (sum, stage) => sum + stage.total);
  int get left => total - done;
}

String nextUp(String title) =>
    'Next: ${title[0].toLowerCase()}${title.substring(1)}';
