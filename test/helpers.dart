import 'package:app_launch/app.dart';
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
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 900);
  addTearDown(tester.view.reset);
  final store = await emptyStore();
  if (saved != null) await store.save(saved);
  final project = await ProjectCubit.restore(store);
  addTearDown(project.close);
  await tester.pumpWidget(AppLaunch(project: project, initialLocation: route));
  await tester.pumpAndSettle();
  return project;
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}
