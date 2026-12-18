import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

class SettingsRepository {
  SettingsRepository(this._prefs);

  static const String _settingsKey = 'dastresa.settings.v1';
  static const String _lastPdfPathKey = 'dastresa.lastPdfPath';
  static const String _themeV4Key = 'dastresa.theme.v4_dastresa';

  final SharedPreferences _prefs;

  AppSettings load() {
    final raw = _prefs.getString(_settingsKey);
    var settings = raw == null ? const AppSettings() : AppSettings.decode(raw);
    if (_prefs.getBool(_themeV4Key) != true) {
      _prefs.setBool(_themeV4Key, true);
      if (settings.themeId == ReaderThemeId.sepia) {
        settings = settings.copyWith(themeId: ReaderThemeId.dark);
        _prefs.setString(_settingsKey, settings.encode());
      }
    }
    return settings;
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
