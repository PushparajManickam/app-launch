import '../../checklist/domain/listing_items.dart';
import '../../project/domain/image_facts.dart';
import '../../project/domain/project.dart';
import '../../project/domain/screenshots.dart';
import '../../release/domain/release_steps.dart';
import '../../screenshots/domain/screenshot_rules.dart';
import '../../validator/domain/asset_checks.dart';
import '../../validator/domain/image_rules.dart';

enum StageName { brand, build, validate, publish }

typedef Stage = ({StageName name, int done, int total, String note});

/// Something the user can do now. [step] is set for a release step, and [size]
/// for a set of screenshots.
typedef Task = ({
  StageName stage,
  String title,
  String why,
  String? step,
  ScreenshotSize? size,
});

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
          size: null,
        ),
      for (final step in stepsLeft)
        (
          stage: StageName.build,
          title: step.title,
          why: step.why,
          step: step.id,
          size: null,
        ),
      for (final kind in ImageKind.values)
        if (kind.store == store) ?_imageTask(project, kind),
      for (final size in ScreenshotSize.values)
        if (size.store == store) ?_screenshotTask(project, size),
      for (final item in itemsLeft)
        (
          stage: StageName.publish,
          title: item.title,
          why: project.ready.contains(item.ready)
              ? 'You said you have this ready. ${item.problem ?? item.help}'
              : item.problem ?? item.help,
          step: null,
          size: null,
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
      size: null,
    );
  }

  static Task? _screenshotTask(Project project, ScreenshotSize size) {
    final set = project.screenshots;
    if (!size.neededBy(set) || set.exportedAt(size) >= size.least) return null;
    final ready = set.readyAt(size).length;
    return (
      stage: StageName.validate,
      title: switch (size) {
        ScreenshotSize.playPhone => 'Make phone screenshots',
        ScreenshotSize.iphone => 'Make 6.9 inch iPhone screenshots',
        ScreenshotSize.ipad => 'Make 13 inch iPad screenshots',
      },
      why: ready >= size.least
          ? '$ready ${ready == 1 ? 'is' : 'are'} ready to export.'
          : ready > 0
          ? 'You have $ready, and need at least ${size.least}.'
          : 'None uploaded yet. You need at least ${size.least}, '
                'and can have ${size.most}.',
      step: null,
      size: size,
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
