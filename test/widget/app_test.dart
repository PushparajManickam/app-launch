import 'package:app_launch/core/services/projects.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  testWidgets('landing demo carries into a new project', (tester) async {
    final container = await pumpApp(tester);
    await tester.enterText(find.byType(TextField).first, 'Hike Log');
    await tester.pump();
    await tester.tap(find.text('Start a project'));
    await tester.pumpAndSettle();
    expect(find.text('Your app'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('publisher')), 'Acme');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('com.acme.hikelog'), findsNWidgets(2));

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create project'));
    await tester.pumpAndSettle();

    final project = container.read(projectsProvider).single;
    expect(project.name, 'Hike Log');
    expect(project.icon!.background, 0xFFFFB81C);
    expect(find.text('Google Play'), findsWidgets);
    expect(find.textContaining('tasks left'), findsNWidgets(2));
  });

  testWidgets('onboarding stops on an invalid ID', (tester) async {
    await pumpApp(tester, location: '/projects/new?name=Hike');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('androidId')),
      'com.example.hike',
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.textContaining('reject com.example'), findsOneWidget);
  });

  testWidgets('ticking a task is saved', (tester) async {
    final container = await pumpApp(
      tester,
      location: '/projects/p1/android',
      projects: [sampleProject],
    );
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(container.read(projectsProvider).single.doneTasks, {'a.account'});
  });

  testWidgets('validator reports a bad file', (tester) async {
    await pumpApp(
      tester,
      location: '/projects/p1/validator',
      projects: [sampleProject],
      files: FakeFileService([(name: 'icon.png', bytes: png(300, 300))]),
    );
    await tester.tap(find.text('Choose images'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 1 would be rejected'), findsOneWidget);
    expect(find.textContaining('Resize it to 512'), findsOneWidget);
  });

  testWidgets('unknown project offers a way back', (tester) async {
    await pumpApp(tester, location: '/projects/nope/icon');
    expect(find.text('This project is not in this browser'), findsOneWidget);
    await tester.tap(find.text('Go to your apps'));
    await tester.pumpAndSettle();
    expect(find.text('Your apps'), findsOneWidget);
  });

  testWidgets('deleting asks first', (tester) async {
    final container = await pumpApp(
      tester,
      location: '/projects',
      projects: [sampleProject],
    );
    await tester.tap(find.byTooltip('Delete Trailmix'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();
    expect(container.read(projectsProvider), hasLength(1));
    await tester.tap(find.byTooltip('Delete Trailmix'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(container.read(projectsProvider), isEmpty);
  });

  // An overflow fails the test, so this covers layout at each width.
  for (final (name, size) in const [
    ('phone', Size(360, 740)),
    ('tablet', Size(820, 1180)),
    ('desktop', Size(1440, 900)),
  ]) {
    testWidgets('every page fits on $name', (tester) async {
      for (final path in [
        '/',
        '/projects',
        '/projects/new',
        '/projects/p1',
        for (final s in [
          'edit',
          'icon',
          'screenshots',
          'validator',
          'android',
          'ios',
          'listing',
          'assistant',
        ])
          '/projects/p1/$s',
      ]) {
        await pumpApp(
          tester,
          location: path,
          size: size,
          projects: [sampleProject],
        );
        expect(tester.takeException(), isNull, reason: path);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
}
