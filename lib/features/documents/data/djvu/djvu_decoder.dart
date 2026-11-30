import 'dart:ffi';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:reader_documents/core/worker/isolate_worker.dart';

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
  var _nextId = 0;

  @override
  void dispose() {
    for (final handle in _documents.values) {
      rdjvuClose(handle);
    }
    _documents.clear();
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
) => (state) {
  final handle = state._documents[documentId];
  if (handle == null) throw StateError('DjVu document $documentId is closed');
  final pixmap = rdjvuRender(handle, pageIndex, width);
  if (pixmap == nullptr) throw DjvuRenderException(pageIndex);
  try {
    final w = rdjvuPixmapWidth(pixmap);
    final h = rdjvuPixmapHeight(pixmap);
    final pixels = rdjvuPixmapData(pixmap).asTypedList(w * h * 4);
    return (w, h, TransferableTypedData.fromList([pixels]));
  } finally {
    rdjvuPixmapFree(pixmap);
  }
};
