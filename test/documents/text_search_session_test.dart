import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/models/document_page_text.dart';
import 'package:reader_documents/features/documents/data/models/document_rect.dart';
import 'package:reader_documents/features/documents/data/text/document_text_source.dart';
import 'package:reader_documents/features/documents/presentation/viewer/common/text_search_session.dart';

/// Pages whose text is one line of words, each 10 wide, or null for a page
/// that fails to load.
final class _Source implements DocumentTextSource {
  _Source(this._pages);

  final List<List<String>?> _pages;
  var requests = 0;

  @override
  int get pageCount => _pages.length;

  @override
  Future<DocumentPageText> pageText(int pageNumber) async {
    requests++;
    final words = _pages[pageNumber - 1];
    if (words == null) throw StateError('unreadable');
    return DocumentPageText.fromLines(pageNumber, [
      [
        for (final (i, word) in words.indexed)
          (word, DocumentRect(i * 10.0, 20, i * 10.0 + 10, 10)),
      ],
    ]);
  }
}

void main() {
  late _Source source;
  late List<(int, DocumentRect)> revealed;
  late int currentPage;

  TextSearchSession session() => TextSearchSession(
    source: source,
    currentPage: () => currentPage,
    reveal: (page, rect) => revealed.add((page, rect)),
  );

  setUp(() {
    source = _Source([
      ['cat', 'dog'],
      null,
      ['dog', 'cat', 'cat'],
    ]);
    revealed = [];
    currentPage = 1;
  });

  test('loads the text once and treats unreadable pages as empty', () async {
    final search = session();
    final preparing = search.prepare();
    expect(search.isPreparing, isTrue);
    await preparing;
    await search.prepare();

    expect(search.isPreparing, isFalse);
    expect(source.requests, 3);
    search.startTextSearch('cat');
    expect(search.matchCount, 3);
  });

  test('starts at the first match from the current page on', () async {
    currentPage = 2;
    final search = session();
    await search.prepare();

    search.startTextSearch('CAT');
    expect(search.currentIndex, 1);
    expect(revealed.single.$1, 3);
    expect(revealed.single.$2.left, 10);
  });

  test('wraps around in both directions', () async {
    final search = session();
    await search.prepare();
    search.startTextSearch('cat');

    search.goToPrevMatch();
    expect(search.currentIndex, 2);
    search.goToNextMatch();
    expect(search.currentIndex, 0);
    expect(revealed.map((r) => r.$1), [1, 3, 1]);
  });

  test('marks the current match among the page highlights', () async {
    currentPage = 3;
    final search = session();
    await search.prepare();
    search.startTextSearch('cat');

    expect(search.highlightsOn(3).map((h) => (h.rect.left, h.active)), [
      (10.0, true),
      (20.0, false),
    ]);
    expect(search.highlightsOn(2), isEmpty);
  });

  test('a query typed before the text loaded runs once it has', () async {
    final search = session();
    search.startTextSearch('dog');
    expect(search.hasMatches, isFalse);

    await search.prepare();
    expect(search.matchCount, 2);
  });

  test('reset clears matches and highlights', () async {
    final search = session();
    await search.prepare();
    search
      ..startTextSearch('dog')
      ..resetTextSearch();

    expect(search.hasMatches, isFalse);
    expect(search.currentIndex, isNull);
    expect(search.highlightsOn(1), isEmpty);
  });

  test('tells a document without any text from one without matches', () async {
    final search = session();
    await search.prepare();
    search.startTextSearch('zebra');
    expect(search.hasMatches, isFalse);
    expect(search.hasNoText, isFalse);

    source = _Source([[], null]);
    final scan = session();
    expect(scan.hasNoText, isFalse);
    await scan.prepare();
    expect(scan.hasNoText, isTrue);
  });
}
