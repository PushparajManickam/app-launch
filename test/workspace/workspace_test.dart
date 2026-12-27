import 'package:app_launch/core/router/app_router.dart';
import 'package:app_launch/features/project/domain/project.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  testWidgets('dashboard opens the chosen step in the chosen store', (
    tester,
  ) async {
    final project = await openApp(tester, Routes.overview, saved: sample);
    expect(find.text('24 checks left for Google Play'), findsOneWidget);
    await tapText(tester, 'App Store');
    expect(find.text('26 checks left for the App Store'), findsOneWidget);

    await tester.tap(find.text('Show steps').at(1));
    await tester.pumpAndSettle();
    expect(find.text('Register the bundle ID'), findsNWidgets(2));
    expect(find.text('com.example.kolamdaily'), findsNWidgets(2));

    await tapText(tester, 'Mark as done');
    expect(find.text('Mark as not done'), findsOneWidget);
    expect(find.text('1 of 7 steps done for iOS'), findsOneWidget);
    expect(project.state!.done, {'ios.bundleId'});

    await tapText(tester, 'Overview');
    expect(find.text('25 checks left for the App Store'), findsOneWidget);
  });

  testWidgets('copy puts the command on the clipboard', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    await openApp(
      tester,
      '${Routes.release}?step=android.bundle',
      saved: sample,
    );
    await tapText(tester, 'Copy');
    expect(copied, 'flutter build appbundle --release');
    expect(find.text('Copied'), findsOneWidget);
    await tapText(tester, 'Try the release build');
    expect(find.text('Copied'), findsNothing);
  });

  testWidgets('listing text is counted, saved and gates its tick', (
    tester,
  ) async {
    final project = await openApp(
      tester,
      Routes.checklist,
      saved: sample,
      width: 390,
    );
    await tapText(tester, 'App name and short description');
    expect(project.state!.done, isEmpty);

    await tester.enterText(find.byType(TextField).at(1), 'a' * 81);
    await tester.pumpAndSettle();
    expect(find.text('1 character too long.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), 'A new kolam');
    await tester.pumpAndSettle();
    expect(find.text('11 of 80 characters'), findsOneWidget);
    await tapText(tester, 'App name and short description');
    expect(project.state!.shortDescription, 'A new kolam');
    expect(project.state!.done, {'play.name'});
    expect(
      find.text('1 of 7 listing items done for Google Play'),
      findsOneWidget,
    );

    // A project always keeps a name.
    await tester.enterText(find.byType(TextField).first, ' ');
    await tester.pumpAndSettle();
    expect(find.text('Enter a name.'), findsOneWidget);
    expect(project.state!.name, 'Kolam Daily');
  });

  testWidgets('a project for one store has no store switch', (tester) async {
    await openApp(
      tester,
      Routes.release,
      saved: sample.copyWith(stores: {Store.appStore}),
    );
    expect(find.text('0 of 7 steps done for iOS'), findsOneWidget);
    expect(find.text('Android'), findsNothing);
  });
}
