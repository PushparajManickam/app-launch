import 'dart:convert';

import 'package:app_launch/core/router/app_router.dart';
import 'package:app_launch/core/theme/app_theme.dart';
import 'package:app_launch/features/logo/presentation/logo_art.dart';
import 'package:app_launch/features/project/data/project_store.dart';
import 'package:app_launch/features/project/domain/logo.dart';
import 'package:app_launch/features/project/domain/project.dart';
import 'package:app_launch/features/project/domain/screenshots.dart';
import 'package:app_launch/features/project/presentation/project_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

const other = Project(
  id: '200',
  name: 'Second App',
  packageId: 'com.example.second',
  stores: {Store.appStore},
);

void main() {
  test('projects are kept apart, and the open one is remembered', () async {
    final store = await emptyStore();
    final cubit = await ProjectCubit.restore(store);
    await cubit.save(sample);
    await cubit.save(other);
    expect(cubit.state!.id, '200', reason: 'a new project opens');

    // Work that ends after another project has opened changes only its own.
    await cubit.save(sample.copyWith(keywords: 'late'));
    expect(cubit.state!.id, '200');
    expect(cubit.byId('')!.keywords, 'late');

    cubit.open('');
    final again = await ProjectCubit.restore(store);
    expect(again.state!.toJson(), sample.copyWith(keywords: 'late').toJson());
    expect(again.projects.map((p) => p.name), ['Kolam Daily', 'Second App']);

    await again.delete('');
    expect(again.state!.id, '200');
    await again.delete('200');
    expect(again.state, isNull);
  });

  test('a damaged project does not hide the others', () async {
    SharedPreferences.setMockInitialValues({'project.100': '{oops'});
    final prefs = await SharedPreferences.getInstance();
    final store = ProjectStore(prefs);
    await store.save(other);
    expect((await store.loadAll()).map((p) => p.id), ['200']);
    expect(prefs.getString('project.unreadable.100'), '{oops');
  });

  testWidgets('a second project is added, opened and deleted', (tester) async {
    final browser = FakeBrowser()
      ..images.addAll({'a': png(54, 120), 'symbol-200': png(80, 80)});
    final project = await openApp(
      tester,
      Routes.overview,
      saved: sample.copyWith(
        screenshots: const ScreenshotSet().withCaptures(
          ScreenshotSize.playPhone,
          ['a'],
          at: 0,
        ),
      ),
      others: [other.copyWith(logo: const Logo(hasSymbol: true))],
      browser: browser,
    );
    await tapText(tester, 'New project');
    await tester.enterText(find.byType(TextField).first, 'Third');
    await tester.enterText(find.byType(TextField).last, 'com.example.third');
    await tester.pumpAndSettle();
    await tapText(tester, 'Continue');
    await tapText(tester, 'Continue');
    await tapText(tester, 'Create project');
    expect(project.projects, hasLength(3));
    expect(project.state!.name, 'Third');
    expect(project.byId('')!.name, 'Kolam Daily');

    await tapText(tester, 'All projects');
    expect(find.text('Your projects'), findsOneWidget);
    await tester.tap(find.text('Open').at(1));
    await tester.pumpAndSettle();
    expect(project.state!.name, 'Second App');
    expect(find.textContaining('left for the App Store'), findsOneWidget);

    // Deletes a project that is not open, and only its own pictures.
    await tapText(tester, 'All projects');
    await tester.tap(find.text('Delete').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete project'));
    await tester.pumpAndSettle();
    expect(find.text('Kolam Daily'), findsNothing);
    expect(project.state!.name, 'Second App');
    expect(browser.images.keys, ['symbol-200']);
  });

  testWidgets('deleting keeps the pictures of a project from another tab', (
    tester,
  ) async {
    final browser = FakeBrowser()
      ..images.addAll({'symbol': png(80, 80), 'symbol-200': png(80, 80)});
    await openApp(
      tester,
      Routes.projects,
      saved: sample.copyWith(logo: const Logo(hasSymbol: true)),
      browser: browser,
    );
    // Changes what is stored, but not what this tab has read.
    SharedPreferences.setMockInitialValues({
      'project': jsonEncode(sample.toJson()),
      'project.200': jsonEncode(other.toJson()),
    });
    await tapText(tester, 'Delete');
    await tapText(tester, 'Delete project');
    expect(browser.images.keys, ['symbol-200']);
  });

  testWidgets('suggestions follow the colours of the uploaded logo', (
    tester,
  ) async {
    final browser = FakeBrowser()
      ..images['symbol'] = png(80, 80, alpha: true, dot: true);
    final project = await openApp(
      tester,
      Routes.screenshots,
      saved: sample.copyWith(logo: const Logo(hasSymbol: true)),
      browser: browser,
    );
    expect(find.text('Suggested from your logo'), findsOneWidget);
    final red = find.bySemanticsLabel(
      'Background #C81E1E, suggested',
      skipOffstage: false,
    );
    await scrollTo(tester, red);
    await tester.tap(red);
    await tester.pumpAndSettle();
    expect(
      project.state!.screenshots.shots.first.ownBackground,
      const Color(0xFFC81E1E),
    );
  });

  testWidgets('any colour can be typed or slid, and resets the export', (
    tester,
  ) async {
    final project = await openApp(tester, Routes.logo, saved: sample);
    await project.save(
      sample.copyWith(logo: Logo(exportedAs: sample.iconDesign)),
    );
    await tester.pumpAndSettle();
    expect(project.state!.iconsExported, isTrue);
    await tapText(tester, 'Choose any color');
    final code = find.byType(TextField);
    await tester.enterText(code, '#12');
    await tester.pumpAndSettle();
    expect(find.textContaining('Use six digits'), findsOneWidget);
    await tester.enterText(code, '#ffeb3b');
    await tester.pumpAndSettle();
    await tapText(tester, 'Use color');
    final logo = project.state!.logo;
    expect(logo.ownBackground, const Color(0xFFFFEB3B));
    expect(project.state!.iconsExported, isFalse);
    expect(Logo.fromJson(logo.toJson()).toJson(), logo.toJson());
    // The initials turn dark by themselves.
    final (_, initials) = coloursOfLogo(const AppTokens(), logo);
    expect(initials.computeLuminance(), lessThan(0.1));
  });
}
