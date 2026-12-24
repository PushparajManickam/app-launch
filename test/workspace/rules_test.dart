import 'package:app_launch/features/checklist/domain/listing_items.dart';
import 'package:app_launch/features/dashboard/domain/readiness.dart';
import 'package:app_launch/features/project/domain/project.dart';
import 'package:app_launch/features/release/domain/release_steps.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  ListingItem item(Store store, String id, Project project) =>
      listingItems(store, project).firstWhere((i) => i.id == id);

  test('character and byte limits', () {
    String? short(String text) => item(
      Store.googlePlay,
      'play.name',
      sample.copyWith(shortDescription: text),
    ).problem;
    expect(short('  '), contains('Fill in'));
    expect(short('a' * 80), isNull);
    expect(short('👩‍🎨' * 80), isNull);
    expect(short('a' * 81), contains('1 character too long'));

    String? subtitle(String text) => item(
      Store.appStore,
      'ios.name',
      sample.copyWith(subtitle: text),
    ).problem;
    expect(subtitle('a' * 30), isNull);
    expect(subtitle('a' * 32), contains('2 characters too long'));

    String? keywords(String text) => item(
      Store.appStore,
      'ios.description',
      sample.copyWith(keywords: text),
    ).problem;
    expect(keywords('a' * 100), isNull);
    expect(keywords('é' * 50), isNull);
    expect(keywords('é' * 51), contains('2 bytes too long'));
  });

  test('every saved id is unique', () {
    final ids = [
      for (final store in Store.values) ...[
        for (final step in releaseSteps(store, sample)) step.id,
        for (final item in listingItems(store, sample)) item.id,
      ],
    ];
    expect(ids, hasLength(6 + 7 + 7 + 8));
    expect(ids.toSet(), hasLength(ids.length));
  });

  test('readiness counts real progress for each store', () {
    final start = Readiness(sample, Store.googlePlay);
    // Only the app name passes the validator so far.
    expect((start.done, start.total), (1, 24));
    expect(Readiness(sample, Store.appStore).total, 27);
    expect(start.tasks.first.title, 'Export the icon set');
    expect(start.tasks[1].title, 'Set the version');

    // The short description is empty, so its tick does not count yet.
    final ticked = sample.copyWith(
      done: {'android.version', 'play.rating', 'play.name', 'ios.age'},
    );
    expect(Readiness(ticked, Store.googlePlay).done, 3);
    expect(
      Readiness(
        ticked.copyWith(shortDescription: 'A new kolam every day'),
        Store.googlePlay,
      ).done,
      // The text now passes the validator too.
      5,
    );
    expect(Readiness(ticked, Store.appStore).done, 2);
  });

  test('iOS steps use the project and escape it for the plist', () {
    final steps = releaseSteps(
      Store.appStore,
      sample.copyWith(name: 'Tom & <Co>', packageId: 'com.tom.my_app'),
    );
    String code(String id) =>
        steps.firstWhere((s) => s.id == id).blocks.first.code;
    expect(code('ios.permissions'), contains('Tom &amp; &lt;Co&gt;'));
    expect(code('ios.record'), contains('SKU: my_app'));
    expect(
      steps.firstWhere((s) => s.id == 'ios.bundleId').warning,
      contains('does not allow underscores'),
    );
  });

  test('a project saved before the checklist existed still opens', () {
    final old = Project.fromJson(const {
      'name': 'Kolam Daily',
      'packageId': 'com.example.kolamdaily',
      'stores': ['googlePlay'],
      'ready': <String>[],
    });
    expect(old.done, isEmpty);
    expect(old.keywords, isEmpty);
    expect(old.iconsExported, isFalse);
    expect(old.images, isEmpty);
  });
}
