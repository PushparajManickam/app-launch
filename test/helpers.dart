import 'dart:io';
import 'dart:typed_data';

import 'package:app_launch/app.dart';
import 'package:app_launch/core/browser/browser.dart';
import 'package:app_launch/features/logo/presentation/symbol_cubit.dart';
import 'package:app_launch/features/project/data/project_store.dart';
import 'package:app_launch/features/project/domain/project.dart';
import 'package:app_launch/features/project/presentation/project_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const sample = Project(
  name: 'Kolam Daily',
  packageId: 'com.example.kolamdaily',
  stores: {Store.googlePlay, Store.appStore},
  ready: {Ready.code},
);

/// A PNG of one solid colour, or clear with a solid circle in the middle.
Uint8List png(
  int width,
  int height, {
  bool alpha = false,
  bool dot = false,
  (int, int, int) colour = (0, 0, 0),
}) {
  final image = img.Image(
    width: width,
    height: height,
    numChannels: alpha ? 4 : 3,
  );
  if (!alpha) image.clear(img.ColorRgb8(colour.$1, colour.$2, colour.$3));
  if (dot) {
    img.fillCircle(
      image,
      x: width ~/ 2,
      y: height ~/ 2,
      radius: width ~/ 4,
      color: img.ColorRgba8(200, 30, 30, 255),
    );
  }
  return img.encodePng(image);
}

class FakeBrowser implements Browser {
  /// What the next file dialog returns.
  PickedFile? file;
  List<PickedFile> files = const [];
  final Map<String, Uint8List> downloads = {};
  final Map<String, Uint8List> images = {};

  /// As in a browser that refuses to store pictures.
  bool broken = false;

  /// As in a browser that has no room left for the project.
  bool full = false;

  @override
  Future<PickedFile?> pickFile(String accept) async => file;

  @override
  Future<List<PickedFile>> pickFiles(String accept) async => files;

  @override
  Future<Uint8List> deflate(Uint8List bytes) async =>
      Uint8List.fromList(zlib.encode(bytes));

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
  Future<void> deleteImage(String key) async {
    if (broken) throw StateError('no storage');
    images.remove(key);
  }

  @override
  Future<void> deleteImages() async {
    if (broken) throw StateError('no storage');
    images.clear();
  }
}

class _FakeStore extends ProjectStore {
  _FakeStore(super._prefs, this._browser);

  final FakeBrowser _browser;

  @override
  Future<void> save(Project project) async {
    if (_browser.full) throw StateError('no storage');
    await super.save(project);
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
  List<Project> others = const [],
  double width = 1440,
  FakeBrowser? browser,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 900);
  addTearDown(tester.view.reset);
  final page = browser ?? FakeBrowser();
  SharedPreferences.setMockInitialValues({});
  final store = _FakeStore(await SharedPreferences.getInstance(), page);
  for (final project in [?saved, ...others]) {
    await store.save(project);
  }
  final project = await ProjectCubit.restore(store);
  addTearDown(project.close);
  final symbol = SymbolCubit(page);
  addTearDown(symbol.close);
  await tester.runAsync(() => symbol.restore(project.projects));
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

/// Scrolls to what [finder] finds. It needs `skipOffstage: false` for a part of
/// the page that is still outside the window.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await scrollTo(tester, find.text(text, skipOffstage: false).first);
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
  await scrollTo(tester, find.text(text, skipOffstage: false).first);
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
