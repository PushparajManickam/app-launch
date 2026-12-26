import 'package:app_launch/features/project/data/project_store.dart';
import 'package:app_launch/features/project/domain/project.dart';
import 'package:app_launch/features/project/presentation/project_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

void main() {
  test('package ID rules', () {
    for (final id in ['com.example.app', 'a.b', 'com.my_app.v2']) {
      expect(isValidPackageId(id), isTrue, reason: id);
    }
    for (final id in [
      '',
      'app',
      'Com.example.app',
      'com.2example.app',
      'com._example',
      'com.my-app',
      'com..app',
      'com.app.',
      'com.my app',
      'com.app\n',
    ]) {
      expect(isValidPackageId(id), isFalse, reason: id);
    }
    expect(appStoreAllows('com.example.app'), isTrue);
    expect(appStoreAllows('com.example.my_app'), isFalse);
  });

  test('initials', () {
    expect(initialsOf('Kolam Daily'), 'KD');
    expect(initialsOf('  one  two three '), 'OT');
    expect(initialsOf('   '), 'A');
    expect(initialsOf('👩‍🎨 studio'), '👩‍🎨S');
  });

  test('a saved project is restored, then deleted', () async {
    final store = await emptyStore();
    final first = await ProjectCubit.restore(store);
    expect(first.state, isNull);
    await first.save(sample);

    final second = await ProjectCubit.restore(store);
    expect(second.state!.toJson(), sample.toJson());
    await second.delete(sample.id);
    expect((await ProjectCubit.restore(store)).state, isNull);
  });

  test('damaged data is set aside, not lost', () async {
    for (final raw in ['{oops', '[]', '{"name":"x"}', '{"name":1}']) {
      SharedPreferences.setMockInitialValues({ProjectStore.key: raw});
      final prefs = await SharedPreferences.getInstance();
      expect(await ProjectStore(prefs).load(), isNull);
      expect(prefs.getString(ProjectStore.unreadableKey), raw);
    }
  });
}
