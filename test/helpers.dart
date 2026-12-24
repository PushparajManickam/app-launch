import 'dart:typed_data';

import 'package:app_launch/app.dart';
import 'package:app_launch/core/browser/browser.dart';
import 'package:app_launch/features/logo/presentation/symbol_cubit.dart';
import 'package:app_launch/features/project/data/project_store.dart';
import 'package:app_launch/features/project/domain/project.dart';
import 'package:app_launch/features/project/presentation/project_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const sample = Project(
  name: 'Kolam Daily',
  packageId: 'com.example.kolamdaily',
  stores: {Store.googlePlay, Store.appStore},
  ready: {Ready.code},
);

class FakeBrowser implements Browser {
  /// What the next file dialog returns.
  PickedFile? file;
  final Map<String, Uint8List> downloads = {};
  final Map<String, Uint8List> images = {};

  /// As in a browser that refuses to store pictures.
  bool broken = false;

  @override
  Future<PickedFile?> pickFile(String accept) async => file;

  @override
  void download(String name, Uint8List bytes) => downloads[name] = bytes;

  @override
  Future<Uint8List?> readImage(String key) async => images[key];

  @override
  Future<void> writeImage(String key, Uint8List bytes) async {
    if (broken) throw StateError('no storage');
    images[key] = bytes;
  }

  @override
  Future<void> deleteImages() async {
    if (broken) throw StateError('no storage');
    images.clear();
  }
}

Future<ProjectStore> emptyStore() async {
  SharedPreferences.setMockInitialValues({});
  return ProjectStore(await SharedPreferences.getInstance());
}

/// Opens the app at [route] in a window [width] pixels wide.
Future<ProjectCubit> openApp(
  WidgetTester tester,
  String route, {
  Project? saved,
  double width = 1440,
  FakeBrowser? browser,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 900);
  addTearDown(tester.view.reset);
  final store = await emptyStore();
  if (saved != null) await store.save(saved);
  final project = await ProjectCubit.restore(store);
  addTearDown(project.close);
  final page = browser ?? FakeBrowser();
  final symbol = SymbolCubit(page);
  addTearDown(symbol.close);
  await tester.runAsync(symbol.restore);
  await tester.pumpWidget(
    AppLaunch(
      project: project,
      symbol: symbol,
      browser: page,
      initialLocation: route,
    ),
  );
  await tester.pumpAndSettle();
  return project;
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

/// Taps [text] and waits for [until], for work that leaves the test's clock,
/// such as drawing or decoding an image.
Future<void> tapAndWait(
  WidgetTester tester,
  String text,
  bool Function() until,
) async {
  await tester.ensureVisible(find.text(text).first);
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    await tester.tap(find.text(text).first);
    for (var i = 0; i < 200 && !until(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 25));
      await tester.pump();
    }
  });
  await tester.pumpAndSettle();
  expect(until(), isTrue, reason: 'after tapping $text');
}
