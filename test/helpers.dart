import 'dart:typed_data';

import 'package:app_launch/app.dart';
import 'package:app_launch/core/routing/app_router.dart';
import 'package:app_launch/core/services/file_service.dart';
import 'package:app_launch/core/services/project_repository.dart';
import 'package:app_launch/shared/models/app_project.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

const sampleProject = AppProject(
  id: 'p1',
  name: 'Trailmix',
  framework: Framework.flutter,
  platforms: {AppPlatform.android, AppPlatform.ios},
  androidId: 'com.acme.trailmix',
  bundleId: 'com.acme.trailmix',
);

Uint8List png(int width, int height, {bool alpha = false}) => img.encodePng(
  img.Image(width: width, height: height, numChannels: alpha ? 4 : 3),
);

class FakeFileService extends FileService {
  FakeFileService([this.images = const []]);
  final List<PickedFile> images;
  final saved = <String, Map<String, List<int>>>{};

  @override
  Future<List<PickedFile>> pickImages() async => images;
  @override
  Future<PickedFile?> pickImage() async => images.firstOrNull;
  @override
  Future<void> saveZip(String fileName, Map<String, List<int>> files) async =>
      saved[fileName] = files;
}

Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  String location = '/',
  Size size = const Size(1280, 900),
  List<AppProject> projects = const [],
  FileService? files,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await ProjectRepository(prefs).save(projects);
  final container = ProviderContainer(
    overrides: [
      preferencesProvider.overrideWithValue(prefs),
      fileServiceProvider.overrideWithValue(files ?? FakeFileService()),
    ],
  );
  addTearDown(container.dispose);
  container.read(routerProvider).go(location);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const AppLaunchApp(webFonts: false),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}
