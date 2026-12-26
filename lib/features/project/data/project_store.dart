import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/project.dart';

/// Keeps the projects in this browser's local storage, each under a key of its
/// own. A list of them could lose a project that another tab has added.
class ProjectStore {
  const ProjectStore(this._prefs);

  /// The key of the project whose id is empty. An earlier version had only
  /// that one.
  static const key = 'project';
  static const unreadableKey = 'project.unreadable';
  static const _openKey = 'openProject';

  static final _keys = RegExp(r'^project(?:\.(\d+))?$');

  final SharedPreferences _prefs;

  static String _keyOf(String id) => id.isEmpty ? key : '$key.$id';

  /// Every project that can be read, the oldest first.
  Future<List<Project>> loadAll() async {
    final ids = [
      for (final stored in _prefs.getKeys())
        if (_keys.firstMatch(stored) case final match?) match.group(1) ?? '',
    ]..sort((a, b) => (int.tryParse(a) ?? 0).compareTo(int.tryParse(b) ?? 0));
    return [for (final id in ids) ?await load(id)];
  }

  Future<Project?> load([String id = '']) async {
    final raw = _prefs.getString(_keyOf(id));
    if (raw == null) return null;
    try {
      return Project.fromJson(jsonDecode(raw) as Map<String, dynamic>, id: id);
    } on Object {
      // Set damaged data aside so that the next save cannot overwrite it.
      await _prefs.setString(
        id.isEmpty ? unreadableKey : '$unreadableKey.$id',
        raw,
      );
      return null;
    }
  }

  Future<void> save(Project project) async {
    if (!await _prefs.setString(
      _keyOf(project.id),
      jsonEncode(project.toJson()),
    )) {
      throw StateError('The browser did not save the project.');
    }
  }

  Future<void> delete(String id) async {
    if (!await _prefs.remove(_keyOf(id))) {
      throw StateError('The browser did not delete the project.');
    }
  }

  /// Whether the browser keeps no other project. Reads the storage again,
  /// because another tab may have added one.
  Future<bool> isOnly(String id) async {
    await _prefs.reload();
    return !_prefs.getKeys().any(
      (stored) => stored != _keyOf(id) && _keys.hasMatch(stored),
    );
  }

  /// The id of the project that was open last.
  String? get openId => _prefs.getString(_openKey);

  Future<void> rememberOpen(String id) => _prefs.setString(_openKey, id);
}
