/// Domain port for optional, explicit summarization.
abstract class SummaryProvider {
  Future<String> summarize({
    required String title,
    required String text,
    required String locale,
  });
}

class SummaryException implements Exception {
  const SummaryException(this.code, [this.detail]);

  /// One of the backend error codes or `network`.
  final String code;
  final String? detail;

  @override
  String toString() => 'SummaryException($code${detail == null ? '' : ': $detail'})';
}
