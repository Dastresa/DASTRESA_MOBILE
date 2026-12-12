import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';
import '../models/app_secrets.dart';
import '../models/tts_params.dart';
import '../utils/hash_utils.dart';

/// Wraps `flutter_secure_storage`; secrets never touch SharedPreferences.
class SecureConfigStore {
  SecureConfigStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const _baseUrlKey = 'tts.baseUrl';
  static const _usernameKey = 'tts.username';
  static const _passwordKey = 'tts.password';
  static const _summaryBaseUrlKey = 'summary.baseUrl';
  static const _summaryApiKey = 'summary.apiKey';
  static const _settingsPinHashKey = 'settings.pinHash';

  final FlutterSecureStorage _storage;

  Future<AppSecrets> load() async {
    final results = await Future.wait([
      _storage.read(key: _baseUrlKey),
      _storage.read(key: _usernameKey),
      _storage.read(key: _passwordKey),
      _storage.read(key: _summaryBaseUrlKey),
      _storage.read(key: _summaryApiKey),
      _storage.read(key: _settingsPinHashKey),
    ]);

    final baseUrl = results[0]?.trim();
    final username = results[1]?.trim();
    final password = results[2];

    return AppSecrets(
      ttsCredentials: TtsCredentials(
        baseUrl: (baseUrl == null || baseUrl.isEmpty)
            ? AppConfig.ttsBaseUrl
            : baseUrl,
        username: (username == null || username.isEmpty)
            ? AppConfig.ttsUsername
            : username,
        password: (password == null || password.isEmpty)
            ? AppConfig.ttsPassword
            : password,
      ),
      summaryBaseUrl: results[3] ?? '',
      summaryApiKey: results[4] ?? '',
      settingsPinHash: results[5] ?? '',
    );
  }

  Future<TtsCredentials> loadTtsCredentials() async =>
      (await load()).ttsCredentials;

  Future<void> saveTtsCredentials(TtsCredentials credentials) async {
    await Future.wait([
      _storage.write(key: _baseUrlKey, value: credentials.baseUrl.trim()),
      _storage.write(key: _usernameKey, value: credentials.username.trim()),
      _storage.write(key: _passwordKey, value: credentials.password),
    ]);
  }

  Future<void> saveSummaryConfig({
    required String baseUrl,
    required String apiKey,
  }) async {
    await Future.wait([
      _storage.write(key: _summaryBaseUrlKey, value: baseUrl.trim()),
      _storage.write(key: _summaryApiKey, value: apiKey.trim()),
    ]);
  }

  Future<void> setSettingsPin(String pin) async {
    if (pin.isEmpty) {
      await _storage.delete(key: _settingsPinHashKey);
    } else {
      await _storage.write(key: _settingsPinHashKey, value: sha256Hex(pin));
    }
  }

  Future<bool> verifySettingsPin(String pin) async {
    final stored = await _storage.read(key: _settingsPinHashKey);
    if (stored == null || stored.isEmpty) return true;
    return stored == sha256Hex(pin);
  }

  Future<bool> hasSettingsPin() async {
    final stored = await _storage.read(key: _settingsPinHashKey);
    return stored != null && stored.isNotEmpty;
  }

  Future<void> clear() => _storage.deleteAll();
}

/// Concrete parameters shared with the TTS cache so a parameter change
/// never replays an old voice.
TtsParams get defaultTtsParams => const TtsParams();
