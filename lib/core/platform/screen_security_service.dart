import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Controls OS-level screen capture protection (`FLAG_SECURE` on Android)
/// while sensitive credentials or the caregiver PIN dialog are displayed.
class ScreenSecurityService {
  ScreenSecurityService._();

  static const MethodChannel _channel =
      MethodChannel('ir.dastresa.dastresa_mobile/security');

  static int _activeLocks = 0;

  static Future<void> acquire() async {
    _activeLocks++;
    await _sync();
  }

  static Future<void> release() async {
    if (_activeLocks <= 0) return;
    _activeLocks--;
    await _sync();
  }

  static Future<void> _sync() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<bool>(
        'setSecureScreen',
        {'enabled': _activeLocks > 0},
      );
    } catch (_) {}
  }
}
