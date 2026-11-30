import 'dart:convert';
import 'dart:ffi';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:reader_documents/core/worker/isolate_worker.dart';

import '../models/document_page_text.dart';
import '../models/document_rect.dart';
import 'djvu_bindings.dart';

/// What [openDjvuDocument] learns about a document without decoding pages.
final class DjvuOpenedDocument {
  const DjvuOpenedDocument({
    required this.id,
    required this.pageSizes,
    required this.outlineJson,
  });

  final int id;

  /// Displayed `(width, height)` of each page in source pixels; `(0, 0)` for
  /// a page whose header could not be read.
  final List<(int, int)> pageSizes;

  final String outlineJson;
}

/// A `size`-square tile of a page render; tile `(col, row)` starts at
/// output pixel `(col * size, row * size)`.
typedef DjvuTile = ({int size, int col, int row});

/// A page the decoder could not render (damaged or unsupported layers).
final class DjvuRenderException implements Exception {
  const DjvuRenderException(this.pageIndex);

  final int pageIndex;

  @override
  String toString() => 'DjvuRenderException: page ${pageIndex + 1}';
}

/// The open native documents of one decoder isolate. Lives only on that
/// isolate: the handles must not be used from any other thread.
final class DjvuDecoderState implements WorkerState {
  final Map<int, Pointer<DjvuDocHandle>> _documents = {};
  final Map<int, List<(int, int)>> _pageSizes = {};
  var _nextId = 0;

  Pointer<DjvuDocHandle> _handle(int documentId) =>
      _documents[documentId] ??
      (throw StateError('DjVu document $documentId is closed'));

  @override
  void dispose() {
    for (final handle in _documents.values) {
      rdjvuClose(handle);
    }
    _documents.clear();
    _pageSizes.clear();
  }
}

// The functions below build the work sent to the decoder isolate. They are
// top-level so each closure captures only its arguments.

/// Opens [path]; null when it is not a readable DjVu file.
DjvuOpenedDocument? Function(DjvuDecoderState) openDjvuDocument(String path) =>
    (state) {
      final nativePath = path.toNativeUtf8();
      final handle = rdjvuOpen(nativePath);
      malloc.free(nativePath);
      if (handle == nullptr) return null;

      final count = rdjvuPageCount(handle);
      final sizes = malloc<Int32>(count * 2);
      rdjvuPageSizes(handle, sizes, count * 2);
      final pageSizes = [
        for (var i = 0; i < count; i++) (sizes[i * 2], sizes[i * 2 + 1]),
      ];
      malloc.free(sizes);

      final outline = rdjvuOutlineJson(handle);
      final outlineJson = outline == nullptr ? '[]' : outline.toDartString();
      if (outline != nullptr) rdjvuStringFree(outline);

      final id = state._nextId++;
      state._documents[id] = handle;
      state._pageSizes[id] = pageSizes;
      return DjvuOpenedDocument(
        id: id,
        pageSizes: pageSizes,
        outlineJson: outlineJson,
      );
    };

void Function(DjvuDecoderState) closeDjvuDocument(int documentId) => (state) {
  final handle = state._documents.remove(documentId);
  if (handle != null) rdjvuClose(handle);
};

/// Renders a page to RGBA, returned as `(width, height, pixels)` with the
/// pixels transferred rather than copied back to the caller.
(int, int, TransferableTypedData) Function(DjvuDecoderState) renderDjvuPage(
  int documentId,
  int pageIndex,
  int width,
) =>
    (state) => _transfer(
      rdjvuRender(state._handle(documentId), pageIndex, width),
      pageIndex,
    );

/// Renders tile `(col, row)` of a page rendered at [width]; see
/// `rdjvu_render_tile`.
(int, int, TransferableTypedData) Function(DjvuDecoderState) renderDjvuTile(
  int documentId,
  int pageIndex,
  int width,
  DjvuTile tile,
) =>
    (state) => _transfer(
      rdjvuRenderTile(
        state._handle(documentId),
        pageIndex,
        width,
        tile.size,
        tile.col,
        tile.row,
      ),
      pageIndex,
    );

(int, int, TransferableTypedData) _transfer(
  Pointer<DjvuPixmapHandle> pixmap,
  int pageIndex,
) {
  if (pixmap == nullptr) throw DjvuRenderException(pageIndex);
  try {
    final w = rdjvuPixmapWidth(pixmap);
    final h = rdjvuPixmapHeight(pixmap);
    final pixels = rdjvuPixmapData(pixmap).asTypedList(w * h * 4);
    return (w, h, TransferableTypedData.fromList([pixels]));
  } finally {
    rdjvuPixmapFree(pixmap);
  }
}

/// Reads the hidden text of a page, with boxes flipped to [DocumentRect]'s
/// bottom-left origin in source pixels.
DocumentPageText Function(DjvuDecoderState) readDjvuPageText(
  int documentId,
  int pageIndex,
) => (state) {
  final json = rdjvuPageTextJson(state._handle(documentId), pageIndex);
  if (json == nullptr) throw DjvuRenderException(pageIndex);
  final String encoded;
  try {
    encoded = json.toDartString();
  } finally {
    rdjvuStringFree(json);
  }
  final pageHeight = state._pageSizes[documentId]![pageIndex].$2;
  return DocumentPageText.fromLines(pageIndex + 1, [
    for (final line in jsonDecode(encoded) as List<Object?>)
      [
        for (final word in (line! as List<Object?>).cast<List<Object?>>())
          (
            word[0]! as String,
            _flip(
              (word[1]! as num).toDouble(),
              (word[2]! as num).toDouble(),
              (word[3]! as num).toDouble(),
              (word[4]! as num).toDouble(),
              pageHeight.toDouble(),
            ),
          ),
      ],
  ]);
};

DocumentRect _flip(double x, double y, double w, double h, double height) =>
    DocumentRect(x, height - y, x + w, height - y - h);
