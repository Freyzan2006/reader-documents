import 'document_rect.dart';

/// A word of [DocumentPageText]: its span in [DocumentPageText.text] and its
/// box on the page.
final class DocumentTextWord {
  const DocumentTextWord({
    required this.start,
    required this.end,
    required this.line,
    required this.rect,
  });

  final int start;
  final int end;

  /// Index of the word's line on its page.
  final int line;

  final DocumentRect rect;
}

/// The text of one page and where each word sits, independent of the
/// document format.
///
/// [text] joins the words with a space and the lines with `\n`. Rects use
/// [DocumentRect]'s convention (origin at the bottom left, y up) in the
/// page's own units: points for PDF, source pixels for DjVu.
final class DocumentPageText {
  DocumentPageText._(this.pageNumber, this.text, this.words);

  factory DocumentPageText.fromLines(
    int pageNumber,
    List<List<(String, DocumentRect)>> lines,
  ) {
    final text = StringBuffer();
    final words = <DocumentTextWord>[];
    for (final (index, line) in lines.indexed) {
      if (index > 0) text.write('\n');
      for (final (position, (word, rect)) in line.indexed) {
        if (position > 0) text.write(' ');
        final start = text.length;
        text.write(word);
        words.add(
          DocumentTextWord(
            start: start,
            end: text.length,
            line: index,
            rect: rect,
          ),
        );
      }
    }
    return DocumentPageText._(pageNumber, text.toString(), words);
  }

  const DocumentPageText.empty(this.pageNumber) : text = '', words = const [];

  final int pageNumber;
  final String text;
  final List<DocumentTextWord> words;

  /// Boxes covering `text[start, end)`, one per line. A range that starts or
  /// ends inside a word gets the matching share of the word's width, assuming
  /// evenly wide characters.
  List<DocumentRect> rectsForRange(int start, int end) {
    final rects = <DocumentRect>[];
    int? line;
    for (final word in words) {
      if (word.end <= start || word.start >= end) continue;
      final length = word.end - word.start;
      final from = (start - word.start).clamp(0, length) / length;
      final to = (end - word.start).clamp(0, length) / length;
      final width = word.rect.right - word.rect.left;
      final rect = DocumentRect(
        word.rect.left + width * from,
        word.rect.top,
        word.rect.left + width * to,
        word.rect.bottom,
      );
      if (word.line == line) {
        rects.last = DocumentRect.boundingRect([rects.last, rect]);
      } else {
        rects.add(rect);
        line = word.line;
      }
    }
    return rects;
  }
}
