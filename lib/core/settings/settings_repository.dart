import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

class SettingsRepository {
  SettingsRepository(this._prefs);

  static const String _settingsKey = 'dastresa.settings.v1';
  static const String _lastPdfPathKey = 'dastresa.lastPdfPath';

  final SharedPreferences _prefs;

  AppSettings load() {
    final raw = _prefs.getString(_settingsKey);
    return raw == null ? const AppSettings() : AppSettings.decode(raw);
  }

  Future<void> save(AppSettings settings) async {
    await _prefs.setString(_settingsKey, settings.encode());
  }

  String? get lastPdfPath => _prefs.getString(_lastPdfPathKey);

  Future<void> setLastPdfPath(String? path) async {
    if (path == null) {
      await _prefs.remove(_lastPdfPathKey);
    } else {
      await _prefs.setString(_lastPdfPathKey, path);
    }
  }

  /// Debug helper used by settings export.
  String exportJson() => jsonEncode(load().toJson());
}
