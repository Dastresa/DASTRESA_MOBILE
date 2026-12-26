import '../models/app_settings.dart';

/// Unified read model representing either a PDF highlight or an OCR region quote.
class SavedQuoteEntry {
  const SavedQuoteEntry({
    required this.text,
    required this.documentTitle,
    required this.pageNumber,
    required this.badgeColorValue,
  });

  final String text;
  final String documentTitle;
  final int pageNumber;
  final int badgeColorValue;
}

/// Pure domain port for loading merged study quotes across local annotation stores.
abstract class SavedQuoteRepository {
  /// Broadcasts whenever underlying highlights or OCR quotes change.
  Stream<void> get changes;

  /// Loads and merges saved highlights and region quotes, resolving titles
  /// against [recentDocuments].
  Future<List<SavedQuoteEntry>> loadAll({
    required List<RecentDocument> recentDocuments,
  });

  void dispose();
}
