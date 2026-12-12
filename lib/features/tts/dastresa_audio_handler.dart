import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/contracts/speech_engine.dart';

/// Exposes TTS playback to OS lock-screen and notification media controls.
class DastresaAudioHandler extends BaseAudioHandler {
  DastresaAudioHandler({AudioPlayer? player})
      : player = player ?? AudioPlayer();

  final AudioPlayer player;

  Future<void> Function()? _onPlay;
  Future<void> Function()? _onPause;
  Future<void> Function()? _onStop;

  void attachCallbacks({
    required Future<void> Function() onPlay,
    required Future<void> Function() onPause,
    required Future<void> Function() onStop,
  }) {
    _onPlay = onPlay;
    _onPause = onPause;
    _onStop = onStop;
  }

  void updateNowPlaying({
    required String title,
    String? subtitle,
  }) {
    mediaItem.add(
      MediaItem(
        id: 'dastresa-tts-$title',
        title: title,
        artist: subtitle ?? 'Dastresa',
      ),
    );
  }

  void syncSpeechState(SpeechState speech) {
    final playing = speech.isPlaying && !speech.isPaused;
    final processingState = speech.isPreparing
        ? AudioProcessingState.loading
        : (speech.isBusy || speech.isPaused)
            ? AudioProcessingState.ready
            : AudioProcessingState.idle;

    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.stop,
        ],
        systemActions: const {
          MediaAction.play,
          MediaAction.pause,
          MediaAction.stop,
        },
        androidCompactActionIndices: const [0, 1],
        processingState: processingState,
        playing: playing,
      ),
    );
  }

  @override
  Future<void> play() async {
    final cb = _onPlay;
    if (cb != null) await cb();
  }

  @override
  Future<void> pause() async {
    final cb = _onPause;
    if (cb != null) await cb();
  }

  @override
  Future<void> stop() async {
    final cb = _onStop;
    if (cb != null) await cb();
    await super.stop();
  }
}
