import 'package:reader_documents/features/documents/data/models/document_page_text.dart';

/// An occurrence of a query: `text[start, end)` on page [pageNumber].
final class DocumentTextMatch {
  const DocumentTextMatch(this.pageNumber, this.start, this.end);

  final int pageNumber;
  final int start;
  final int end;

  @override
  bool operator ==(Object other) =>
      other is DocumentTextMatch &&
      other.pageNumber == pageNumber &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(pageNumber, start, end);

  @override
  String toString() => 'DocumentTextMatch($pageNumber, $start, $end)';
}

/// Every occurrence of [query] in [pages], in page order. Case-insensitive;
/// runs of whitespace in the query match a single space or line break, so a
/// phrase is found across the end of a line.
List<DocumentTextMatch> findTextMatches(
  String query,
  Iterable<DocumentPageText> pages,
) {
  final needle = searchableText(query.trim().replaceAll(_whitespace, ' '));
  if (needle.isEmpty) return const [];
  return [
    for (final page in pages)
      for (final start in _occurrences(searchableText(page.text), needle))
        DocumentTextMatch(page.pageNumber, start, start + needle.length),
  ];
}

/// [text] lower-cased with line breaks as spaces, keeping every offset: a
/// character whose lower case is longer (such as `İ`) stays as it is.
String searchableText(String text) {
  final out = StringBuffer();
  for (final unit in text.split('')) {
    if (unit == '\n') {
      out.write(' ');
    } else {
      final lower = unit.toLowerCase();
      out.write(lower.length == unit.length ? lower : unit);
    }
  }
  return out.toString();
}

Iterable<int> _occurrences(String haystack, String needle) sync* {
  var from = 0;
  while (true) {
    final index = haystack.indexOf(needle, from);
    if (index < 0) return;
    yield index;
    from = index + needle.length;
  }
}

final _whitespace = RegExp(r'\s+');
