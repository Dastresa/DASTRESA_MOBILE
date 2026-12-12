import 'package:flutter_test/flutter_test.dart';
import 'package:dastresa_mobile/core/utils/text_chunker.dart';

void main() {
  group('chunkText', () {
    test('keeps short text in one chunk', () {
      final chunks = chunkText('سلام دنیا.');
      expect(chunks, hasLength(1));
      expect(chunks.first.text, 'سلام دنیا.');
      expect(chunks.first.start, 0);
    });

    test('splits at sentence boundaries without losing text', () {
      final text = '${'جمله کوتاه. ' * 30}پایان.';
      final chunks = chunkText(text, maxCharacters: 80);
      expect(chunks.length, greaterThan(1));
      final rebuilt = chunks.map((c) => c.text).join(' ');
      expect(rebuilt.contains('پایان.'), isTrue);
      for (final chunk in chunks) {
        expect(chunk.text.length, lessThanOrEqualTo(200));
      }
    });

    test('returns no chunks for blank input', () {
      expect(chunkText('   '), isEmpty);
    });
  });
}
