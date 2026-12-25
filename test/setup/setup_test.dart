import 'package:app_launch/core/router/app_router.dart';
import 'package:app_launch/features/logo/presentation/app_icon.dart';
import 'package:app_launch/features/project/domain/backdrop.dart';
import 'package:app_launch/features/project/domain/logo.dart';
import 'package:app_launch/features/project/domain/project.dart';
import 'package:app_launch/features/setup/presentation/setup_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

const emptyListing = {
  'shortDescription': '',
  'subtitle': '',
  'keywords': '',
  'done': <String>[],
  'logo': {
    'background': 'violet',
    'size': 100,
    'hasSymbol': false,
    'exportedAs': '',
  },
  'images': <String, Object>{},
  'screenshots': {
    'shots': [
      {'background': 'violet', 'caption': '', 'captures': <String, String>{}},
      {'background': 'lavender', 'caption': '', 'captures': <String, String>{}},
      {'background': 'night', 'caption': '', 'captures': <String, String>{}},
    ],
    'exportedAs': <String, String>{},
    'iphoneOnly': false,
  },
};

void main() {
  test('editing keeps the listing text and progress', () {
    final saved = sample.copyWith(keywords: 'kolam', done: {'ios.age'});
    final edited = (SetupCubit(saved)..setName('Kolam')).project;
    expect(edited.toJson(), {...saved.toJson(), 'name': 'Kolam'});
  });

  test('Continue waits for each step to be valid', () {
    final cubit = SetupCubit(null)..next();
    expect(cubit.state.step, 0);

    cubit
      ..setName('   ')
      ..setPackageId('com.example.kolamdaily')
      ..next();
    expect(cubit.state.step, 0);

    cubit
      ..setName(' Kolam Daily ')
      ..next();
    expect(cubit.state.step, 1);

    cubit
      ..toggleStore(Store.googlePlay)
      ..toggleStore(Store.appStore)
      ..next();
    expect(cubit.state.step, 1);

    cubit
      ..toggleStore(Store.appStore)
      ..next()
      ..next();
    expect(cubit.state.step, 2);

    cubit.toggleReady(Ready.icon);
    expect(cubit.project.toJson(), {
      ...emptyListing,
      'name': 'Kolam Daily',
      'packageId': 'com.example.kolamdaily',
      'stores': ['appStore'],
      'ready': ['icon'],
    });

    cubit
      ..back()
      ..back()
      ..back();
    expect(cubit.state.step, 0);
  });

  testWidgets('editing shows the icon made in the logo studio', (tester) async {
    await openApp(
      tester,
      Routes.setup,
      saved: sample.copyWith(logo: const Logo(background: Backdrop.night)),
    );
    final icon = tester.widget<AppIcon>(find.byType(AppIcon));
    expect(icon.project.logo.background, Backdrop.night);
  });

  testWidgets('setup creates, edits and deletes a project', (tester) async {
    final project = await openApp(tester, Routes.setup, width: 390);
    FilledButton button() => tester.widget(find.byType(FilledButton));
    expect(button().onPressed, isNull);

    await tester.enterText(find.byType(TextField).first, 'K' * 40);
    await tester.pump();
    expect(find.text('30 of 30 characters'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Kolam Daily');
    await tester.enterText(find.byType(TextField).last, 'Kolam');
    await tester.pumpAndSettle();
    expect(find.textContaining('Use lowercase words'), findsOneWidget);
    expect(button().onPressed, isNull);

    await tester.enterText(find.byType(TextField).last, 'com.kolam.my_app');
    await tester.pumpAndSettle();
    expect(find.textContaining('does not allow underscores'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'com.kolam.daily');
    await tester.pumpAndSettle();

    await tapText(tester, 'Continue');
    await tapText(tester, 'App Store');
    expect(find.text('Publishing to Google Play'), findsOneWidget);
    await tapText(tester, 'Continue');
    await tapText(tester, 'Screenshots');
    await tapText(tester, 'Create project');

    expect(find.text('23 checks left for Google Play'), findsOneWidget);
    expect(project.state!.toJson(), {
      ...emptyListing,
      'name': 'Kolam Daily',
      'packageId': 'com.kolam.daily',
      'stores': ['googlePlay'],
      'ready': ['screenshots'],
    });

    await tapText(tester, 'Edit project');
    expect(find.text('com.kolam.daily'), findsWidgets);
    await tapText(tester, 'Continue');
    await tapText(tester, 'Continue');
    await tapText(tester, 'Save project');

    await tapText(tester, 'Delete project');
    await tapText(tester, 'Keep project');
    expect(project.state, isNotNull);
    await tapText(tester, 'Delete project');
    await tester.tap(find.widgetWithText(FilledButton, 'Delete project'));
    await tester.pumpAndSettle();
    expect(project.state, isNull);
    expect(find.textContaining('Your app works'), findsOneWidget);
  });
}
