import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../shared/models/app_project.dart';

/// Overridden in main() and in tests.
final preferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override preferencesProvider'),
);

final projectRepositoryProvider = Provider(
  (ref) => ProjectRepository(ref.watch(preferencesProvider)),
);

/// Stores projects in the browser.
/// shortcut: the last tab to save wins, add a storage listener or a backend
/// when people edit the same project in two tabs.
class ProjectRepository {
  ProjectRepository(this._prefs);
  final SharedPreferences _prefs;

  static const _key = 'projects.v1';
  static const _backupKey = 'projects.v1.unreadable';

  List<AppProject> load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return const [];
    try {
      return [
        for (final p in jsonDecode(raw) as List)
          AppProject.fromJson(p as Map<String, dynamic>),
      ];
    } catch (_) {
      // Keep the unreadable data: the next save would otherwise erase it.
      _prefs.setString(_backupKey, raw);
      return const [];
    }
  }

  Future<void> save(List<AppProject> projects) async {
    final ok = await _prefs.setString(
      _key,
      jsonEncode([for (final p in projects) p.toJson()]),
    );
    if (!ok) throw StateError('The browser refused to store the project.');
  }
}
