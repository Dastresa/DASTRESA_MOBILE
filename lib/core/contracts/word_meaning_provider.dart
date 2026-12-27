/// Domain port for instant in-reader dictionary & contextual word definitions.
class WordMeaningRequest {
  const WordMeaningRequest({
    required this.word,
    this.contextSentence = '',
    this.targetLanguage = 'fa',
  });

  final String word;
  final String contextSentence;
  final String targetLanguage;
}

class WordMeaningResult {
  const WordMeaningResult({
    required this.word,
    required this.meaning,
  });

  final String word;
  final String meaning;
}

class WordMeaningException implements Exception {
  const WordMeaningException(this.code, [this.detail]);

  /// One of `not_configured`, `invalid_key`, `rate_limited`, `network`,
  /// `too_long`, or `failed`.
  final String code;
  final String? detail;

  @override
  String toString() =>
      'WordMeaningException($code${detail == null ? '' : ': $detail'})';
}

abstract class WordMeaningProvider {
  Future<bool> isConfigured();
  Future<WordMeaningResult> lookup(WordMeaningRequest request);
}
