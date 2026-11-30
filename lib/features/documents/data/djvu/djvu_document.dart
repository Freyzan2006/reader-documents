import 'dart:convert';

import '../models/document_outline_node.dart';
import '../models/document_page_text.dart';
import '../text/document_text_source.dart';
import 'djvu_worker.dart';

/// An open DjVu document whose pages are decoded on demand by [worker].
final class DjvuDocument implements DocumentTextSource {
  DjvuDocument._(this._worker, this._id, this.pageSizes, this.outline);

  static Future<DjvuDocument> open(DjvuWorker worker, String path) async {
    final opened = await worker.open(path);
    return DjvuDocument._(
      worker,
      opened.id,
      normalizePageSizes(opened.pageSizes),
      parseDjvuOutline(opened.outlineJson),
    );
  }

  final DjvuWorker _worker;
  final int _id;
  var _closed = false;

  /// Displayed `(width, height)` of every page, in source pixels.
  final List<(int, int)> pageSizes;

  final List<DocumentOutlineNode> outline;

  @override
  int get pageCount => pageSizes.length;

  @override
  Future<DocumentPageText> pageText(int pageNumber) async {
    if (_closed) return DocumentPageText.empty(pageNumber);
    final text = await _worker.pageText(_id, pageNumber - 1).result;
    return text ?? DocumentPageText.empty(pageNumber);
  }

  /// Decodes page [index] (0-based) scaled to [width] pixels. A closed
  /// document renders nothing: the task completes with null.
  Task<DjvuRaster> renderPage(int index, int width) =>
      _closed ? Task(Future.value(), () {}) : _worker.render(_id, index, width);

  /// Decodes one tile of page [index] as rendered at [width] pixels.
  Task<DjvuRaster> renderTile(int index, int width, DjvuTile tile) => _closed
      ? Task(Future.value(), () {})
      : _worker.renderTile(_id, index, width, tile);

  void close() {
    if (_closed) return;
    _closed = true;
    _worker.close(_id);
  }
}

/// A page whose header could not be read takes the size of its nearest
/// readable neighbour, so the page still gets a slot in the layout.
List<(int, int)> normalizePageSizes(List<(int, int)> sizes) {
  bool readable((int, int) size) => size.$1 > 0 && size.$2 > 0;
  final fallback = sizes.firstWhere(readable, orElse: () => (1, 1));
  var last = fallback;
  return [
    for (final size in sizes)
      if (readable(size)) last = size else last,
  ];
}

List<DocumentOutlineNode> parseDjvuOutline(String json) {
  List<DocumentOutlineNode> nodes(Object? value) => [
    if (value is List)
      for (final node in value.whereType<Map<String, Object?>>())
        DocumentOutlineNode(
          title: (node['title'] as String?)?.trim() ?? '',
          pageNumber: node['page'] as int?,
          children: nodes(node['children']),
        ),
  ];
  try {
    return nodes(jsonDecode(json));
  } on FormatException {
    return const [];
  }
}
