import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bridges to the optional Android HOME launcher alias in `MainActivity.kt`.
class AndroidLauncherService {
  AndroidLauncherService._();

  static const MethodChannel _channel =
      MethodChannel('ir.dastresa.dastresa_mobile/launcher');

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  static Future<bool> isEnabled() async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('isLauncherEnabled') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> setEnabled(bool enabled) async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'setLauncherEnabled',
            {'enabled': enabled},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openHomeSettings() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<bool>('openHomeSettings');
    } catch (_) {}
  }
}
