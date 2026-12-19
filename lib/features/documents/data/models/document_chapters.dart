import 'document_outline_node.dart';

class DocumentChapter {
  const DocumentChapter({
    required this.title,
    required this.pageNumber,
    required this.depth,
  });

  final String title;
  final int pageNumber;
  final int depth;

  bool get isTopLevel => depth == 0;
}

class DocumentChapters {
  factory DocumentChapters.of(List<DocumentOutlineNode> outline) =>
      _cache[outline] ??= DocumentChapters(outline);

  DocumentChapters(List<DocumentOutlineNode> outline)
    : _chapters = _flatten(outline, 0).toList()
        ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));

  static final _cache = Expando<DocumentChapters>();

  final List<DocumentChapter> _chapters;

  bool get isEmpty => _chapters.isEmpty;

  Iterable<DocumentChapter> get topLevel =>
      _chapters.where((chapter) => chapter.isTopLevel);

  DocumentChapter? at(int pageNumber) {
    DocumentChapter? found;
    for (final chapter in _chapters) {
      if (chapter.pageNumber > pageNumber) break;
      found = chapter;
    }
    return found;
  }

  static Iterable<DocumentChapter> _flatten(
    List<DocumentOutlineNode> nodes,
    int depth,
  ) sync* {
    for (final node in nodes) {
      final page = node.pageNumber;
      final title = node.title.trim();
      if (page != null && title.isNotEmpty) {
        yield DocumentChapter(title: title, pageNumber: page, depth: depth);
      }
      yield* _flatten(node.children, depth + 1);
    }
  }
}
