import 'dart:async';
import 'dart:io';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/contracts/speech_engine.dart';
import '../../core/utils/persian_text.dart';
import '../../core/utils/text_chunker.dart';
import 'dastresa_audio_handler.dart';
import 'gradio_tts_client.dart';
import 'tts_cache.dart' show TtsException, TtsExceptionKind;

/// Reads text aloud with the private neural voice, preloading the next chunk
/// while the current one plays. Falls back to the offline OS voice whenever
/// the network, credentials, or server fail.
class NeuralSpeechEngine implements SpeechEngine {
  NeuralSpeechEngine({
    required GradioTtsClient client,
    DastresaAudioHandler? audioHandler,
  })  : _client = client,
        _audioHandler = audioHandler,
        _player = audioHandler?.player ?? AudioPlayer() {
    _audioHandler?.attachCallbacks(
      onPlay: resume,
      onPause: pause,
      onStop: stop,
    );
    _player.processingStateStream.listen((processingState) {
      if (processingState == ProcessingState.completed) {
        _finishChunk();
      }
    });
    _player.playbackEventStream.listen(
      (_) {},
      onError: (Object error, StackTrace stack) {
        final completer = _chunkDone;
        if (completer != null && !completer.isCompleted) {
          completer.completeError(error, stack);
        }
      },
    );
  }

  final GradioTtsClient _client;
  final DastresaAudioHandler? _audioHandler;
  final AudioPlayer _player;
  final FlutterTts _deviceTts = FlutterTts();
  final StreamController<SpeechState> _states =
      StreamController<SpeechState>.broadcast();

  SpeechState _state = const SpeechState();
  int _runId = 0;
  Completer<void>? _chunkDone;
  bool _deviceTtsReady = false;
  SpeechSource _source = SpeechSource.neural;

  /// Device-TTS resume state: the full utterance, the offset at which the
  /// current utterance started, and the last reported word offset.
  String? _deviceText;
  int _deviceBase = 0;
  int _deviceProgress = 0;

  @override
  SpeechState get state => _state;

  @override
  Stream<SpeechState> get states => _states.stream;

  void _emit(SpeechState next) {
    _state = next;
    _audioHandler?.syncSpeechState(next);
    if (!_states.isClosed) _states.add(next);
  }

  void _finishChunk() {
    final completer = _chunkDone;
    if (completer != null && !completer.isCompleted) completer.complete();
  }

  @override
  Future<void> speak(
    String text, {
    SpeechSource preferred = SpeechSource.neural,
    bool prefetch = true,
    String? title,
    String? subtitle,
  }) async {
    await stop();
    if (title != null && title.isNotEmpty) {
      _audioHandler?.updateNowPlaying(title: title, subtitle: subtitle);
    }
    final runId = ++_runId;
    final normalized = normalizeForSpeech(text);
    if (normalized.isEmpty) return;

    final chunks = chunkText(normalized);
    if (chunks.isEmpty) return;

    _emit(
      SpeechState(
        isPreparing: true,
        source: SpeechSource.neural,
        activeChunk: chunks.first,
      ),
    );

    if (preferred == SpeechSource.device || !await _client.isConfigured()) {
      await _speakWithDevice(
        normalized,
        runId,
        notice: preferred == SpeechSource.neural
            ? 'reader_tts_unconfigured'
            : null,
      );
      return;
    }

    File? current;
    try {
      current = await _client.synthesizeToFile(chunks.first.text);
    } on TtsException catch (error) {
      if (runId != _runId) return;
      await _speakWithDevice(
        normalized,
        runId,
        notice: error.kind == TtsExceptionKind.notConfigured
            ? 'reader_tts_unconfigured'
            : 'reader_tts_fallback',
      );
      return;
    }

    if (runId != _runId) return;

    for (var index = 0; index < chunks.length; index++) {
      if (runId != _runId) return;
      if (current == null) break;

      final chunk = chunks[index];
      _source = SpeechSource.neural;
      _emit(
        SpeechState(
          isPlaying: true,
          source: SpeechSource.neural,
          activeChunk: chunk,
        ),
      );

      Future<File?>? prefetched;
      if (prefetch && index + 1 < chunks.length) {
        prefetched = _prefetch(chunks[index + 1]);
      }

      try {
        await _playFile(current, runId);
      } catch (_) {
        if (runId != _runId) return;
        await _speakWithDevice(
          normalized.substring(chunk.start),
          runId,
          notice: 'reader_tts_fallback',
        );
        return;
      }

      if (runId != _runId) return;
      if (index + 1 >= chunks.length) break;

      File? next = prefetched == null ? null : await prefetched;
      if (runId != _runId) return;

      if (next == null) {
        try {
          next = await _client.synthesizeToFile(chunks[index + 1].text);
        } on TtsException {
          if (runId != _runId) return;
          await _speakWithDevice(
            normalized.substring(chunks[index + 1].start),
            runId,
            notice: 'reader_tts_fallback',
          );
          return;
        }
      }
      current = next;
    }

    if (runId != _runId) return;
    _emit(const SpeechState());
  }

  Future<File?> _prefetch(TtsChunk chunk) async {
    try {
      return await _client.synthesizeToFile(chunk.text);
    } catch (_) {
      return null;
    }
  }

  Future<void> _playFile(File file, int runId) async {
    final done = Completer<void>();
    _chunkDone = done;
    try {
      await _player.setFilePath(file.path);
      if (runId != _runId) {
        await _player.stop();
        return;
      }
      unawaited(_player.play());
      await done.future;
    } finally {
      if (identical(_chunkDone, done)) _chunkDone = null;
    }
  }

  Future<void> _configureDeviceTts() async {
    if (_deviceTtsReady) return;
    try {
      await _deviceTts.setLanguage('fa-IR');
    } catch (_) {
      await _deviceTts.setLanguage('fa');
    }
    try {
      await _deviceTts.awaitSpeakCompletion(true);
      await _deviceTts.setSpeechRate(0.45);
      await _deviceTts.setPitch(1.0);
      await _deviceTts.setVolume(1.0);
      _deviceTts.setProgressHandler((text, start, end, word) {
        _deviceProgress = start;
      });
    } catch (_) {
      // Some platforms do not support every setting; speaking may still work.
    }
    _deviceTtsReady = true;
  }

  Future<void> _speakWithDevice(
    String text,
    int runId, {
    String? notice,
    int baseOffset = 0,
    String? fullText,
  }) async {
    _source = SpeechSource.device;
    _deviceText = fullText ?? text;
    _deviceBase = baseOffset;
    _deviceProgress = 0;
    _emit(
      SpeechState(
        isPreparing: true,
        source: SpeechSource.device,
        message: notice,
      ),
    );
    try {
      await _configureDeviceTts();
      if (runId != _runId) return;
      _emit(
        SpeechState(
          isPlaying: true,
          source: SpeechSource.device,
          message: notice,
        ),
      );
      await _deviceTts.speak(text);
      if (runId != _runId) return;
      _emit(const SpeechState());
    } catch (error) {
      if (runId != _runId) return;
      _emit(
        SpeechState(
          source: SpeechSource.device,
          message: notice,
          error: error.toString(),
        ),
      );
    }
  }

  @override
  Future<void> pause() async {
    if (!_state.isPlaying) return;
    try {
      if (_source == SpeechSource.neural) {
        await _player.pause();
      } else {
        // OS TTS pause is unreliable on Android; stop and remember the last
        // word so [resume] can continue from roughly the same place.
        await _deviceTts.stop();
      }
    } catch (_) {
      // Pausing is best-effort; playback can still be stopped.
    }
    _emit(_state.copyWith(isPaused: true));
  }

  @override
  Future<void> resume() async {
    if (!_state.isPlaying || !_state.isPaused) return;

    if (_source == SpeechSource.neural) {
      try {
        unawaited(_player.play());
      } catch (_) {
        // Ignore and let the user stop/restart.
      }
      _emit(_state.copyWith(isPaused: false));
      return;
    }

    final fullText = _deviceText;
    final start = (_deviceBase + _deviceProgress).clamp(
      0,
      fullText?.length ?? 0,
    );
    if (fullText == null || start >= fullText.length) {
      _emit(_state.copyWith(isPaused: false));
      return;
    }
    await _speakWithDevice(
      fullText.substring(start),
      _runId,
      baseOffset: start,
      fullText: fullText,
    );
  }

  @override
  Future<void> stop() async {
    _runId++;
    _finishChunk();
    try {
      await _player.stop();
    } catch (_) {}
    try {
      await _deviceTts.stop();
    } catch (_) {}
    if (_state.isBusy || _state.isPaused) {
      _emit(const SpeechState());
    }
  }

  @override
  Future<void> dispose() async {
    _runId++;
    await _player.dispose();
    await _states.close();
  }
}
