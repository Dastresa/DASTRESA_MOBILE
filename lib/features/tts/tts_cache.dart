import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/models/tts_params.dart';
import '../../core/utils/hash_utils.dart';

/// On-device audio cache keyed by `SHA-256(text + ttsParams)`.
class TtsCache {
  TtsCache._(this.directory);

  static const String _engineVersion = 'v1';

  final Directory directory;

  static Future<TtsCache> create() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory(
      '${support.path}${Platform.pathSeparator}tts_cache',
    );
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return TtsCache._(dir);
  }

  /// Used when the support directory is unavailable (e.g. a locked device).
  static TtsCache at(Directory dir) {
    if (!kIsWeb && !dir.existsSync()) dir.createSync(recursive: true);
    return TtsCache._(dir);
  }

  String keyFor(String text, TtsParams params) =>
      sha256Hex('$_engineVersion|${params.cacheKeyPart}|$text');

  File fileFor(String text, TtsParams params) => File(
        '${directory.path}${Platform.pathSeparator}${keyFor(text, params)}.wav',
      );

  bool has(String text, TtsParams params) {
    if (kIsWeb) return false;
    final file = fileFor(text, params);
    return file.existsSync() && file.lengthSync() > 512;
  }

  Future<int> totalBytes() async {
    if (kIsWeb || !directory.existsSync()) return 0;
    var total = 0;
    await for (final entity in directory.list()) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }

  Future<void> clear() async {
    if (kIsWeb || !directory.existsSync()) return;
    await for (final entity in directory.list()) {
      try {
        await entity.delete(recursive: true);
      } catch (_) {
        // A file may still be open by the audio player; skip it.
      }
    }
  }
}

class TtsException implements Exception {
  const TtsException(this.kind, this.message);

  final TtsExceptionKind kind;
  final String message;

  @override
  String toString() => 'TtsException(${kind.name}: $message)';
}

enum TtsExceptionKind { notConfigured, auth, network, server, contract }
