import '../utils/text_chunker.dart';

enum SpeechSource { neural, device }

class SpeechState {
  const SpeechState({
    this.isPlaying = false,
    this.isPaused = false,
    this.isPreparing = false,
    this.activeChunk,
    this.source = SpeechSource.neural,
    this.message,
    this.error,
  });

  final bool isPlaying;
  final bool isPaused;
  final bool isPreparing;
  final TtsChunk? activeChunk;
  final SpeechSource source;
  final String? message;
  final String? error;

  bool get isBusy => isPlaying || isPreparing;

  SpeechState copyWith({
    bool? isPlaying,
    bool? isPaused,
    bool? isPreparing,
    TtsChunk? activeChunk,
    bool clearChunk = false,
    SpeechSource? source,
    String? message,
    bool clearMessage = false,
    String? error,
    bool clearError = false,
  }) {
    return SpeechState(
      isPlaying: isPlaying ?? this.isPlaying,
      isPaused: isPaused ?? this.isPaused,
      isPreparing: isPreparing ?? this.isPreparing,
      activeChunk: clearChunk ? null : (activeChunk ?? this.activeChunk),
      source: source ?? this.source,
      message: clearMessage ? null : (message ?? this.message),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Domain port for read-aloud. The PDF feature only depends on this surface,
/// so the neural/offline implementations can be swapped freely.
abstract class SpeechEngine {
  Stream<SpeechState> get states;
  SpeechState get state;

  Future<void> speak(
    String text, {
    SpeechSource preferred = SpeechSource.neural,
    bool prefetch = true,
    String? title,
    String? subtitle,
  });

  Future<void> pause();

  Future<void> resume();

  Future<void> stop();

  Future<void> dispose();
}
