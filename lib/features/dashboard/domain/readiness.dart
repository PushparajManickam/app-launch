import '../../checklist/domain/listing_items.dart';
import '../../project/domain/project.dart';
import '../../release/domain/release_steps.dart';

enum StageName { brand, build, validate, publish }

typedef Stage = ({StageName name, int done, int total, String note});

/// Something the user can do now. [step] is set for release steps.
typedef Task = ({String title, String why, String? step});

/// How far [project] is from review in one store.
class Readiness {
  Readiness(Project project, Store store) {
    final steps = releaseSteps(store, project);
    final items = listingItems(store, project);
    final stepsLeft = steps.where((s) => !project.done.contains(s.id)).toList();
    final itemsLeft = items.where((i) => !i.isDone(project)).toList();

    stages = [
      // shortcut: nothing to count until the tools exist, wire up in phase 4.
      (
        name: StageName.brand,
        done: 0,
        total: 5,
        note: 'Logo studio is still being built',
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
        done: 0,
        total: 6,
        note: 'Validator is still being built',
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
      for (final step in stepsLeft)
        (title: step.title, why: step.why, step: step.id),
      for (final item in itemsLeft)
        (
          title: item.title,
          why: project.ready.contains(item.ready)
              ? 'You said you have this ready. ${item.problem ?? item.help}'
              : item.problem ?? item.help,
          step: null,
        ),
    ];
  }

  late final List<Stage> stages;
  late final List<Task> tasks;

  int get done => stages.fold(0, (sum, stage) => sum + stage.done);
  int get total => stages.fold(0, (sum, stage) => sum + stage.total);
  int get left => total - done;
}

String nextUp(String title) =>
    'Next: ${title[0].toLowerCase()}${title.substring(1)}';
