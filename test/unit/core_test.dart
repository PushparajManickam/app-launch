import 'package:app_launch/core/services/project_repository.dart';
import 'package:app_launch/core/services/readiness.dart';
import 'package:app_launch/core/utils/validators.dart';
import 'package:app_launch/features/ai_assistant/assistant_engine.dart';
import 'package:app_launch/features/store_publishing/listing_exporter.dart';
import 'package:app_launch/shared/models/app_project.dart';
import 'package:app_launch/shared/models/icon_design.dart';
import 'package:app_launch/shared/models/store_listing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

void main() {
  test('identifiers follow store rules', () {
    expect(Validators.androidId('com.acme.notes'), isNull);
    for (final bad in [
      'notes',
      'com.1acme.notes',
      'com.acme-x.notes',
      'com..a',
      'com.example.notes',
      '',
    ]) {
      expect(Validators.androidId(bad), isNotNull, reason: bad);
    }
    expect(Validators.bundleId('com.acme-x.notes'), isNull);
    expect(Validators.bundleId('com.acme_x.notes'), isNotNull);
  });

  test('suggested IDs are always valid', () {
    for (final (who, app) in [
      ('', ''),
      ('Acme Inc.', '2048 Ünïque!'),
      ('99', '7'),
    ]) {
      final id = suggestAppId(who, app);
      expect(Validators.androidId(id), isNull, reason: id);
      expect(Validators.bundleId(id), isNull, reason: id);
    }
  });

  test('version and build number', () {
    expect(Validators.version('1.0.0'), isNull);
    expect(Validators.version('1.0'), isNotNull);
    expect(Validators.buildNumber('0'), isNotNull);
    expect(Validators.buildNumber('2100000001'), isNotNull);
    expect(Validators.buildNumber('12'), isNull);
  });

  test('suggested icons keep the letter readable', () {
    expect(
      IconDesign.forName('a', background: 0xFFFFB81C).foreground,
      0xFF241900,
    );
    expect(
      IconDesign.forName('a', background: 0xFF1D4ED8).foreground,
      0xFFFFFFFF,
    );
  });

  test('keywords are counted in bytes', () {
    final listing = const StoreListing().set(ListingField.keywords, 'é' * 51);
    expect(listing.lengthOf(ListingField.keywords), 102);
    expect(listing.problem(ListingField.keywords), contains('2 over'));
  });

  test('an optional field that is too long still blocks iOS', () {
    final listing = const StoreListing()
        .set(ListingField.title, 'Trailmix')
        .set(ListingField.description, 'Plan hikes.')
        .set(ListingField.keywords, 'hiking')
        .set(ListingField.supportUrl, 'https://acme.dev/help');
    expect(listing.problemsFor(AppPlatform.ios), isEmpty);
    expect(
      listing.set(ListingField.subtitle, 'x' * 31).problemsFor(AppPlatform.ios),
      hasLength(1),
    );
  });

  test('project survives a save and load', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = ProjectRepository(await SharedPreferences.getInstance());
    final project = sampleProject.copyWith(
      icon: const IconDesign(kind: GlyphKind.symbol, backgroundEnd: 0xFF000000),
      doneTasks: {'a.account'},
      listing: const StoreListing().set(ListingField.title, 'Trailmix'),
    );
    await repo.save([project]);
    expect(repo.load().single.toJson(), project.toJson());
  });

  test('unreadable data is kept, not erased', () async {
    SharedPreferences.setMockInitialValues({'projects.v1': '{broken'});
    final prefs = await SharedPreferences.getInstance();
    expect(ProjectRepository(prefs).load(), isEmpty);
    expect(prefs.getString('projects.v1.unreadable'), '{broken');
  });

  test('task ids are unique and automatic tasks link to a tool', () {
    final tasks = [
      for (final p in AppPlatform.values)
        for (final phase in phasesFor(p)) ...phase.tasks,
    ];
    expect(tasks.map((t) => t.id).toSet(), hasLength(tasks.length));
    for (final t in tasks.where((t) => t.auto != null)) {
      expect(t.section, isNotNull, reason: t.id);
    }
    for (final f in Framework.values) {
      for (final t in tasks) {
        expect(
          t.code?.call(sampleProject.copyWith(framework: f)),
          anyOf(isNull, isNotEmpty),
        );
      }
    }
  });

  test('readiness reaches zero only when automatic checks pass too', () {
    final ticked = sampleProject.copyWith(
      doneTasks: {
        for (final phase in phasesFor(AppPlatform.android))
          for (final t in phase.tasks) t.id,
      },
    );
    final before = Readiness(ticked, AppPlatform.android);
    expect(before.remaining.map((t) => t.id), [
      'a.listing',
      'a.icon',
      'a.privacy',
    ]);
    expect(before.headline, '3 tasks left');
    final ready = ticked.copyWith(
      icon: const IconDesign(),
      listing: const StoreListing()
          .set(ListingField.title, 'Trailmix')
          .set(ListingField.shortDescription, 'Plan hikes')
          .set(ListingField.description, 'Plan hikes with friends.')
          .set(ListingField.privacyUrl, 'https://acme.dev/privacy'),
    );
    expect(Readiness(ready, AppPlatform.android).headline, 'Ready to submit');
  });

  test('listing export only includes filled fields for chosen stores', () {
    final files = buildListingFiles(
      sampleProject.copyWith(
        platforms: {AppPlatform.android},
        listing: const StoreListing()
            .set(ListingField.title, 'Trailmix')
            .set(ListingField.keywords, 'hike'),
      ),
    );
    expect(files.keys, ['fastlane/metadata/android/en-US/title.txt']);
  });

  test('assistant answers from topics and project state', () {
    expect(answerQuestion('APK or AAB?', sampleProject), contains('bundle'));
    expect(
      answerQuestion('I lost my upload key', sampleProject),
      contains('reset'),
    );
    expect(
      answerQuestion('what should I do next', sampleProject),
      contains('tasks left'),
    );
    expect(answerQuestion('zebra', sampleProject), contains('do not have'));
    for (final q in suggestedQuestions) {
      expect(
        answerQuestion(q, sampleProject),
        isNot(contains('do not have')),
        reason: q,
      );
    }
  });
}
