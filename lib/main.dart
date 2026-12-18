import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'features/tts/dastresa_audio_handler.dart';
import 'features/tts/tts_cache.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Keep the status bar readable on every reader theme.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  try {
    final prefs = await SharedPreferences.getInstance();
    final cache = await _createCache();
    final audioHandler = await _createAudioHandler();
    runApp(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          ttsCacheProvider.overrideWithValue(cache),
          audioHandlerProvider.overrideWithValue(audioHandler),
        ],
        child: const DastresaApp(),
      ),
    );
  } catch (error, stack) {
    runApp(DastresaErrorApp(message: '$error\n$stack'));
  }
}

Future<DastresaAudioHandler> _createAudioHandler() async {
  try {
    return await AudioService.init<DastresaAudioHandler>(
      builder: DastresaAudioHandler.new,
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'ir.dastresa.dastresa_mobile.channel.audio',
        androidNotificationChannelName: 'خوانش صوتی دسترسا',
        androidNotificationOngoing: true,
      ),
    );
  } catch (_) {
    return DastresaAudioHandler();
  }
}

Future<TtsCache> _createCache() async {
  if (kIsWeb) {
    return TtsCache.at(Directory('dastresa_tts'));
  }
  try {
    return await TtsCache.create();
  } catch (_) {
    return TtsCache.at(
      Directory(
        '${Directory.systemTemp.path}${Platform.pathSeparator}dastresa_tts',
      ),
    );
  }
}
