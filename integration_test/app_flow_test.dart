import 'package:app_launch/app.dart';
import 'package:app_launch/core/services/project_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('create a project in a real browser', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [preferencesProvider.overrideWithValue(prefs)],
        child: const AppLaunchApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start a project'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Create project'));
    await tester.pumpAndSettle();
    expect(find.textContaining('tasks left'), findsWidgets);
    expect(prefs.getString('projects.v1'), contains('Trailmix'));
  });
}
