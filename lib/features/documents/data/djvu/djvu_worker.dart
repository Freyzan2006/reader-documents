import 'dart:isolate';
import 'dart:typed_data';

import 'package:reader_documents/core/worker/isolate_worker.dart';

import '../models/document_page_text.dart';
import 'djvu_decoder.dart';

export 'package:reader_documents/core/worker/task.dart';

export 'djvu_decoder.dart'
    show DjvuOpenedDocument, DjvuRenderException, DjvuTile;

/// The file is missing, unreadable, or not a DjVu document.
final class DjvuOpenException implements Exception {
  const DjvuOpenException(this.path, {this.cause});

  final String path;

  /// Set when the decoder itself failed (for example, the native library
  /// is missing from the build) rather than rejecting the file.
  final String? cause;

  @override
  String toString() =>
      'DjvuOpenException: cannot open $path${cause == null ? '' : ' ($cause)'}';
}

/// A page rendered to RGBA pixels (alpha always opaque).
final class DjvuRaster {
  const DjvuRaster({
    required this.width,
    required this.height,
    required this.rgba,
  });

  final int width;
  final int height;
  final Uint8List rgba;
}

/// The native DjVu decoder on its own background isolate. Decoding a page
/// can take hundreds of milliseconds on a slow phone; nothing here blocks the
/// UI isolate.
///
/// Renders are [Task]s: newest first, cancellable, and dropped together when
/// their document closes.
final class DjvuWorker {
  DjvuWorker._(this._worker);

  static Future<DjvuWorker> spawn({String debugName = 'djvu'}) async =>
      DjvuWorker._(
        await IsolateWorker.spawn(DjvuDecoderState.new, debugName: debugName),
      );

  final IsolateWorker<DjvuDecoderState> _worker;

  Future<DjvuOpenedDocument> open(String path) async {
    final DjvuOpenedDocument? opened;
    try {
      opened = await _worker.run(openDjvuDocument(path));
    } on RemoteError catch (error) {
      throw DjvuOpenException(path, cause: '$error');
    } on WorkerDisposedException catch (error) {
      throw DjvuOpenException(path, cause: '$error');
    }
    if (opened == null) throw DjvuOpenException(path);
    return opened;
  }

  /// Decodes page [pageIndex] of [documentId] at [width] pixels. Fails with
  /// a [RemoteError] when the page cannot be decoded.
  Task<DjvuRaster> render(int documentId, int pageIndex, int width) =>
      _raster(renderDjvuPage(documentId, pageIndex, width), documentId);

  /// Decodes one tile of page [pageIndex] as rendered at [width] pixels.
  Task<DjvuRaster> renderTile(
    int documentId,
    int pageIndex,
    int width,
    DjvuTile tile,
  ) => _raster(renderDjvuTile(documentId, pageIndex, width, tile), documentId);

  Task<DjvuRaster> _raster(
    (int, int, TransferableTypedData) Function(DjvuDecoderState) render,
    int documentId,
  ) => _worker
      .schedule(render, group: documentId)
      .map(
        (raster) => DjvuRaster(
          width: raster.$1,
          height: raster.$2,
          rgba: raster.$3.materialize().asUint8List(),
        ),
      );

  /// Reads the hidden text of a page; queued like renders and dropped with
  /// them when the document closes.
  Task<DocumentPageText> pageText(int documentId, int pageIndex) => _worker
      .schedule(readDjvuPageText(documentId, pageIndex), group: documentId);

  void close(int documentId) {
    _worker.cancelGroup(documentId);
    _worker.run(closeDjvuDocument(documentId)).ignore();
  }

  /// Closes every document still open and stops the isolate.
  void dispose() => _worker.dispose();
}
