import '../config/app_config.dart';

class TtsChunk {
  const TtsChunk({
    required this.text,
    required this.start,
    required this.end,
  });

  final String text;

  /// Offsets in the original page text, used to highlight the matching
  /// paragraph while audio is playing.
  final int start;
  final int end;
}

const String _sentenceEnd = '.!?؟!…;:';
const String _softBreak = '،,؛\n';

/// Splits page text into speakable chunks without cutting words, honouring
/// sentence punctuation first and commas/line breaks as fallbacks.
List<TtsChunk> chunkText(
  String input, {
  int maxCharacters = AppConfig.ttsChunkCharacters,
}) {
  final text = input.trim();
  if (text.isEmpty) return const [];

  final chunks = <TtsChunk>[];
  var cursor = 0;

  while (cursor < text.length) {
    final remaining = text.length - cursor;
    if (remaining <= maxCharacters) {
      final tail = text.substring(cursor).trim();
      if (tail.isNotEmpty) {
        chunks.add(TtsChunk(text: tail, start: cursor, end: text.length));
      }
      break;
    }

    final windowEnd = cursor + maxCharacters;
    var splitAt = -1;

    for (var i = windowEnd; i > cursor; i--) {
      final char = text[i - 1];
      if (_sentenceEnd.contains(char)) {
        splitAt = i;
        break;
      }
    }
    if (splitAt == -1) {
      for (var i = windowEnd; i > cursor; i--) {
        final char = text[i - 1];
        if (_softBreak.contains(char) || char == ' ') {
          splitAt = i;
          break;
        }
      }
    }
    if (splitAt <= cursor) splitAt = windowEnd;

    final piece = text.substring(cursor, splitAt).trim();
    if (piece.isNotEmpty) {
      chunks.add(TtsChunk(text: piece, start: cursor, end: splitAt));
    }
    cursor = splitAt;
  }

  return chunks;
}
