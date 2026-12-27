import 'package:dastresa_mobile/core/models/app_settings.dart';
import 'package:dastresa_mobile/features/highlight/saved_quote_repository.dart';
import 'package:dastresa_mobile/features/pdf_reader/pdf_highlights.dart';
import 'package:dastresa_mobile/features/pdf_reader/region_ocr.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'merges PDF highlights and OCR quotes with title resolution and revision stream',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPrefsSavedQuoteRepository(prefs);
      addTearDown(repo.dispose);

      var changeEvents = 0;
      final sub = repo.changes.listen((_) => changeEvents++);
      addTearDown(sub.cancel);

      final recents = [
        RecentDocument(
          path: '/storage/books/simone-weil.pdf',
          title: 'simone-weil.pdf',
          lastPage: 4,
          lastOpenedAt: DateTime(2026, 1, 1),
        ),
      ];

      await PdfHighlightStore.save(
        PdfHighlight(
          id: 'hl-1',
          documentId: '/storage/books/simone-weil.pdf',
          pageNumber: 2,
          rects: const [Rect.fromLTWH(0.1, 0.2, 0.5, 0.05)],
          text: 'نقل‌قول اول از پی‌دی‌اف',
          color: 0xFFFDE047,
          createdAt: DateTime(2026, 1, 2),
        ),
        prefs: prefs,
      );

      await RegionQuoteStore.save(
        const RegionQuote(
          '/storage/scans/notes.pdf',
          7,
          Rect.fromLTWH(0.1, 0.1, 0.8, 0.2),
          'متن استخراج‌شده از تصویر',
        ),
        prefs: prefs,
      );

      final merged = await repo.loadAll(recentDocuments: recents);
      expect(changeEvents, 2);
      expect(merged, hasLength(2));
      expect(merged[0].documentTitle, 'simone-weil');
      expect(merged[0].pageNumber, 2);
      expect(merged[0].badgeColorValue, 0xFFFDE047);
      expect(merged[1].documentTitle, 'notes');
      expect(merged[1].pageNumber, 7);
    },
  );
}
