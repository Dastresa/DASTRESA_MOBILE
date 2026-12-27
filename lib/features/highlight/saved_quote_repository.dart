import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/contracts/saved_quote_repository.dart';
import '../../core/models/app_settings.dart';
import '../pdf_reader/pdf_highlights.dart';
import '../pdf_reader/region_ocr.dart';

/// SharedPreferences-backed implementation of [SavedQuoteRepository].
class SharedPrefsSavedQuoteRepository implements SavedQuoteRepository {
  SharedPrefsSavedQuoteRepository(this._prefs) {
    PdfHighlightStore.revision.addListener(_notifyChanged);
    RegionQuoteStore.revision.addListener(_notifyChanged);
  }

  static const List<int> _defaultRegionPalette = [0xFFFDE047, 0xFFBBF7D0];

  final SharedPreferences _prefs;
  final StreamController<void> _changes = StreamController<void>.broadcast();
  bool _disposed = false;

  @override
  Stream<void> get changes => _changes.stream;

  void _notifyChanged() {
    if (!_disposed && !_changes.isClosed) {
      _changes.add(null);
    }
  }

  String _cleanTitle(String raw) {
    final name = raw.split(RegExp(r'[/\\]')).last;
    return name.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');
  }

  String _titleForDocumentId(
    String documentId,
    List<RecentDocument> recentDocuments,
  ) {
    for (final doc in recentDocuments) {
      if (doc.path == documentId || doc.title == documentId) {
        return _cleanTitle(doc.title);
      }
    }
    return _cleanTitle(documentId);
  }

  @override
  Future<List<SavedQuoteEntry>> loadAll({
    required List<RecentDocument> recentDocuments,
  }) async {
    final items = <SavedQuoteEntry>[];

    try {
      final pdfHighlights = await PdfHighlightStore.loadAll(prefs: _prefs);
      for (final highlight in pdfHighlights) {
        final trimmed = highlight.text.trim();
        if (trimmed.isEmpty) continue;
        items.add(
          SavedQuoteEntry(
            text: trimmed,
            documentTitle: _titleForDocumentId(
              highlight.documentId,
              recentDocuments,
            ),
            pageNumber: highlight.pageNumber,
            badgeColorValue: highlight.color,
          ),
        );
      }
    } catch (_) {}

    try {
      final quotes = await RegionQuoteStore.loadAll(prefs: _prefs);
      for (var i = 0; i < quotes.length; i++) {
        final quote = quotes[i];
        final trimmed = quote.text.trim();
        if (trimmed.isEmpty) continue;
        items.add(
          SavedQuoteEntry(
            text: trimmed,
            documentTitle: _cleanTitle(quote.path),
            pageNumber: quote.page,
            badgeColorValue:
                _defaultRegionPalette[i % _defaultRegionPalette.length],
          ),
        );
      }
    } catch (_) {}

    return items;
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    PdfHighlightStore.revision.removeListener(_notifyChanged);
    RegionQuoteStore.revision.removeListener(_notifyChanged);
    _changes.close();
  }
}

/// Reactive application controller exposing merged highlights and region quotes
/// across HomeScreen and HighlightsTab without duplicating persistence logic.
class SavedQuotesController
    extends StateNotifier<AsyncValue<List<SavedQuoteEntry>>> {
  SavedQuotesController(this._repository, this._readRecentDocuments)
    : super(const AsyncValue.loading()) {
    _subscription = _repository.changes.listen((_) {
      unawaited(refresh());
    });
    unawaited(refresh());
  }

  final SavedQuoteRepository _repository;
  final List<RecentDocument> Function() _readRecentDocuments;
  StreamSubscription<void>? _subscription;

  Future<void> refresh() async {
    try {
      final entries = await _repository.loadAll(
        recentDocuments: _readRecentDocuments(),
      );
      if (mounted) {
        state = AsyncValue.data(entries);
      }
    } catch (error, stackTrace) {
      if (mounted) {
        state = AsyncValue.error(error, stackTrace);
      }
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
