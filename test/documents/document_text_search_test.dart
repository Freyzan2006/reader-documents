import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/application/search/document_text_search.dart';
import 'package:reader_documents/features/documents/data/models/document_page_text.dart';
import 'package:reader_documents/features/documents/data/models/document_rect.dart';

/// A word box `width` wide at `left`, on line [line] (lines 20 apart).
(String, DocumentRect) _word(String text, double left, double width, int line) {
  final top = 100.0 - line * 20;
  return (text, DocumentRect(left, top, left + width, top - 10));
}

void main() {
  final page = DocumentPageText.fromLines(4, [
    [_word('Hello', 0, 50, 0), _word('DjVu', 60, 40, 0)],
    [_word('world', 0, 50, 1)],
  ]);

  group('DocumentPageText', () {
    test('joins words with spaces and lines with line breaks', () {
      expect(page.text, 'Hello DjVu\nworld');
      expect(page.words.map((w) => (w.start, w.end, w.line)), [
        (0, 5, 0),
        (6, 10, 0),
        (11, 16, 1),
      ]);
    });

    test('covers a range with one box per line', () {
      final rects = page.rectsForRange(0, 16);
      expect(rects.map((r) => (r.left, r.top, r.right, r.bottom)), [
        (0.0, 100.0, 100.0, 90.0),
        (0.0, 80.0, 50.0, 70.0),
      ]);
    });

    test('finds the word under a point, or the nearest within reach', () {
      expect(page.wordAt(70, 95)?.start, 6);
      expect(page.wordAt(55, 95), isNull);
      expect(page.wordAt(55, 95, reach: 6)?.start, 0);
      expect(page.wordAt(500, 500, reach: double.infinity)?.start, 6);
    });

    test('maps a point to the nearest caret offset', () {
      expect(page.offsetAt(0, 95), 0);
      expect(page.offsetAt(20, 95), 2);
      expect(page.offsetAt(99, 95), 10);
      expect(page.offsetAt(30, 75), 14);
      expect(const DocumentPageText.empty(1).offsetAt(0, 0), isNull);
    });

    test('gives a partial word its share of the width', () {
      final rect = page.rectsForRange(1, 3).single;
      expect((rect.left, rect.right), (10.0, 30.0));
    });
  });

  group('findTextMatches', () {
    final other = DocumentPageText.fromLines(7, [
      [_word('hello', 0, 50, 0), _word('HELLO', 60, 50, 0)],
    ]);

    test('finds every occurrence, ignoring case, in page order', () {
      expect(findTextMatches('hello', [page, other]), const [
        DocumentTextMatch(4, 0, 5),
        DocumentTextMatch(7, 0, 5),
        DocumentTextMatch(7, 6, 11),
      ]);
    });

    test('matches a phrase across a line break', () {
      expect(findTextMatches('  djvu   WORLD ', [page]), const [
        DocumentTextMatch(4, 6, 16),
      ]);
    });

    test('finds nothing for a blank query', () {
      expect(findTextMatches('  ', [page]), isEmpty);
    });

    test('keeps offsets when lower case would change the length', () {
      final turkish = DocumentPageText.fromLines(1, [
        [_word('İstanbul', 0, 80, 0), _word('kitap', 90, 50, 0)],
      ]);
      expect(findTextMatches('kitap', [turkish]), const [
        DocumentTextMatch(1, 9, 14),
      ]);
    });
  });
}
