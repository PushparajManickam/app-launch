import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/project.dart';

/// Keeps the one project in this browser's local storage.
class ProjectStore {
  const ProjectStore(this._prefs);

  static const key = 'project';
  static const unreadableKey = 'project.unreadable';

  final SharedPreferences _prefs;

  Future<Project?> load() async {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      return Project.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      // Set damaged data aside so that the next save cannot overwrite it.
      await _prefs.setString(unreadableKey, raw);
      return null;
    }
  }

  Future<void> save(Project project) async {
    if (!await _prefs.setString(key, jsonEncode(project.toJson()))) {
      throw StateError('The browser did not save the project.');
    }
  }

  Future<void> delete() async {
    if (!await _prefs.remove(key)) {
      throw StateError('The browser did not delete the project.');
    }
  }
}
