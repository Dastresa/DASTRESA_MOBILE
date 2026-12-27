import 'dart:async';
import 'dart:math';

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
  static const _geminiApiKeyKey = 'dictionary.geminiApiKey';
  static const _settingsPinHashKey = 'settings.pinHash';
  static const _settingsPinSaltKey = 'settings.pinSalt';
  static const _pinFailedAttemptsKey = 'settings.pinFailedAttempts';
  static const _pinLockedUntilKey = 'settings.pinLockedUntilMs';
  static const _pinLockoutTierKey = 'settings.pinLockoutTier';
  static const int _pinHashRounds = 5000;
  static const int maxPinAttempts = 5;
  static const List<int> _lockoutScheduleSeconds = [30, 60, 120, 300, 600];

  final FlutterSecureStorage _storage;
  Future<void> _pinLockQueue = Future<void>.value();

  Future<T> _withPinLock<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _pinLockQueue = _pinLockQueue.catchError((_) {}).then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  String _hashPinWithSalt(String pin, String salt) {
    var digest = sha256Hex('$salt:$pin');
    for (var i = 1; i < _pinHashRounds; i++) {
      digest = sha256Hex('$salt:$digest:$i');
    }
    return digest;
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  Future<AppSecrets> load() async {
    final results = await Future.wait([
      _storage.read(key: _baseUrlKey),
      _storage.read(key: _usernameKey),
      _storage.read(key: _passwordKey),
      _storage.read(key: _summaryBaseUrlKey),
      _storage.read(key: _summaryApiKey),
      _storage.read(key: _geminiApiKeyKey),
      _storage.read(key: _settingsPinHashKey),
    ]);

    final baseUrl = results[0]?.trim();
    final username = results[1]?.trim();
    final password = results[2];
    final storedGeminiKey = results[5]?.trim();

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
      geminiApiKey: (storedGeminiKey == null || storedGeminiKey.isEmpty)
          ? AppConfig.geminiApiKey
          : storedGeminiKey,
      settingsPinHash: results[6] ?? '',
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

  Future<String> loadGeminiApiKey() async => (await load()).geminiApiKey;

  /// Reads only the user's personal Gemini API key saved in secure storage,
  /// never exposing a build-time shared fallback key in editable UI fields.
  Future<String> loadUserGeminiApiKey() async =>
      (await _storage.read(key: _geminiApiKeyKey))?.trim() ?? '';

  Future<bool> hasUserGeminiApiKey() async =>
      (await loadUserGeminiApiKey()).isNotEmpty;

  bool hasSharedGeminiApiKey() => AppConfig.geminiApiKey.trim().isNotEmpty;

  Future<void> saveGeminiApiKey(String apiKey) async {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      await _storage.delete(key: _geminiApiKeyKey);
      return;
    }
    if (RegExp(r'[\x00-\x1F\x7F\s]').hasMatch(trimmed)) {
      throw const FormatException('Invalid Gemini API key format');
    }
    await _storage.write(key: _geminiApiKeyKey, value: trimmed);
  }

  Future<void> setSettingsPin(String pin) => _withPinLock(() async {
    if (pin.isEmpty) {
      await Future.wait([
        _storage.delete(key: _settingsPinHashKey),
        _storage.delete(key: _settingsPinSaltKey),
      ]);
    } else {
      final salt = _generateSalt();
      final hash = _hashPinWithSalt(pin, salt);
      await Future.wait([
        _storage.write(key: _settingsPinSaltKey, value: salt),
        _storage.write(key: _settingsPinHashKey, value: hash),
      ]);
    }
  });

  Future<bool> verifySettingsPin(String pin) => _withPinLock(() async {
    if (await _getPinLockoutRemainingSecondsUnsafe() > 0) {
      return false;
    }

    final stored = await _storage.read(key: _settingsPinHashKey);
    if (stored == null || stored.isEmpty) return true;

    final salt = await _storage.read(key: _settingsPinSaltKey);
    if (salt == null || salt.isEmpty) {
      // One-time transparent upgrade from legacy unsalted SHA-256 hash.
      if (_constantTimeEquals(stored, sha256Hex(pin))) {
        final nextSalt = _generateSalt();
        final nextHash = _hashPinWithSalt(pin, nextSalt);
        await Future.wait([
          _storage.write(key: _settingsPinSaltKey, value: nextSalt),
          _storage.write(key: _settingsPinHashKey, value: nextHash),
        ]);
        return true;
      }
      return false;
    }

    return _constantTimeEquals(stored, _hashPinWithSalt(pin, salt));
  });

  Future<int> _getPinLockoutRemainingSecondsUnsafe() async {
    final raw = await _storage.read(key: _pinLockedUntilKey);
    final ms = int.tryParse(raw ?? '');
    if (ms == null) return 0;
    final until = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    if (!now.isBefore(until)) {
      await _storage.delete(key: _pinLockedUntilKey);
      return 0;
    }
    return until.difference(now).inSeconds + 1;
  }

  Future<int> getPinLockoutRemainingSeconds() =>
      _withPinLock(_getPinLockoutRemainingSecondsUnsafe);

  Future<void> resetPinLockout() => _withPinLock(() async {
    await Future.wait([
      _storage.delete(key: _pinFailedAttemptsKey),
      _storage.delete(key: _pinLockedUntilKey),
      _storage.delete(key: _pinLockoutTierKey),
    ]);
  });

  Future<int> recordFailedPinAttempt() => _withPinLock(() async {
    final existingLock = await _getPinLockoutRemainingSecondsUnsafe();
    if (existingLock > 0) return existingLock;

    final raw = await _storage.read(key: _pinFailedAttemptsKey);
    final attempts = (int.tryParse(raw ?? '') ?? 0) + 1;
    if (attempts >= maxPinAttempts) {
      final rawTier = await _storage.read(key: _pinLockoutTierKey);
      final tier = (int.tryParse(rawTier ?? '') ?? 0)
          .clamp(0, _lockoutScheduleSeconds.length - 1);
      final seconds = _lockoutScheduleSeconds[tier];
      final nextTier = (tier + 1).clamp(0, _lockoutScheduleSeconds.length - 1);
      final until = DateTime.now().add(Duration(seconds: seconds));
      await Future.wait([
        _storage.delete(key: _pinFailedAttemptsKey),
        _storage.write(
          key: _pinLockedUntilKey,
          value: until.millisecondsSinceEpoch.toString(),
        ),
        _storage.write(key: _pinLockoutTierKey, value: nextTier.toString()),
      ]);
      return seconds;
    }
    await _storage.write(
      key: _pinFailedAttemptsKey,
      value: attempts.toString(),
    );
    return 0;
  });

  Future<bool> hasSettingsPin() async {
    final stored = await _storage.read(key: _settingsPinHashKey);
    return stored != null && stored.isNotEmpty;
  }

  Future<void> clear() => _storage.deleteAll();
}

/// Concrete parameters shared with the TTS cache so a parameter change
/// never replays an old voice.
TtsParams get defaultTtsParams => const TtsParams();
