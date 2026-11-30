import 'dart:async';
import 'dart:collection';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'djvu_bindings.dart';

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

/// A command that threw on the worker isolate.
final class _WorkerFailure {
  const _WorkerFailure(this.message);
  final String message;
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

/// What [DjvuWorker.open] learns about a document without decoding pages.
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

/// A pending render that can be dropped before the worker reaches it.
final class DjvuRenderJob {
  DjvuRenderJob._(this._worker, this._id, this.result);

  final DjvuWorker _worker;
  final int _id;

  /// Completes with null if the page failed to decode or the job was
  /// cancelled.
  final Future<DjvuRaster?> result;

  void cancel() => _worker._cancel(_id);
}

/// Runs the native DjVu decoder on a background isolate. Decoding a page can
/// take hundreds of milliseconds, so nothing here blocks the UI isolate.
///
/// Renders run newest-first: when the reader scrolls fast, the page now on
/// screen is decoded before the ones already scrolled past.
final class DjvuWorker {
  DjvuWorker._(this._isolate, this._commands, ReceivePort responses)
    : _responses = responses {
    _responses.listen(_onResponse);
  }

  static Future<DjvuWorker> spawn({String debugName = 'djvu'}) async {
    final responses = ReceivePort('$debugName-responses');
    final ready = Completer<SendPort>();
    late final StreamSubscription<Object?> first;
    final setup = ReceivePort();
    first = setup.listen((message) {
      ready.complete(message! as SendPort);
      first.cancel();
      setup.close();
    });
    final isolate = await Isolate.spawn(
      _workerMain,
      (setup.sendPort, responses.sendPort),
      debugName: debugName,
      errorsAreFatal: false,
    );
    return DjvuWorker._(isolate, await ready.future, responses);
  }

  final Isolate _isolate;
  final SendPort _commands;
  final ReceivePort _responses;
  final Map<int, Completer<Object?>> _pending = {};
  var _nextId = 0;
  var _disposed = false;

  Future<DjvuOpenedDocument> open(String path) async {
    final response = await _request((id) => _Open(id, path));
    if (response is _WorkerFailure) {
      throw DjvuOpenException(path, cause: response.message);
    }
    if (response is! DjvuOpenedDocument) throw DjvuOpenException(path);
    return response;
  }

  DjvuRenderJob render(int documentId, int pageIndex, int width) {
    final id = _nextId++;
    final result = _request(
      (_) => _Render(id, documentId, pageIndex, width),
      id: id,
    );
    return DjvuRenderJob._(
      this,
      id,
      // A render that threw shows as a damaged page.
      result.then((value) => value is DjvuRaster ? value : null),
    );
  }

  void close(int documentId) {
    if (_disposed) return;
    _commands.send(_Close(documentId));
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _responses.close();
    _isolate.kill(priority: Isolate.immediate);
    for (final completer in _pending.values) {
      completer.complete(null);
    }
    _pending.clear();
  }

  void _cancel(int id) {
    if (_disposed) return;
    _commands.send(_Cancel(id));
  }

  Future<Object?> _request(_Command Function(int id) build, {int? id}) {
    if (_disposed) return Future.value();
    final requestId = id ?? _nextId++;
    final completer = Completer<Object?>();
    _pending[requestId] = completer;
    _commands.send(build(requestId));
    return completer.future;
  }

  void _onResponse(Object? message) {
    final (id, payload) = message! as (int, Object?);
    final value = switch (payload) {
      (int width, int height, TransferableTypedData pixels) => DjvuRaster(
        width: width,
        height: height,
        rgba: pixels.materialize().asUint8List(),
      ),
      _ => payload,
    };
    _pending.remove(id)?.complete(value);
  }
}

sealed class _Command {
  const _Command();
}

final class _Open extends _Command {
  const _Open(this.id, this.path);
  final int id;
  final String path;
}

final class _Render extends _Command {
  const _Render(this.id, this.documentId, this.pageIndex, this.width);
  final int id;
  final int documentId;
  final int pageIndex;
  final int width;
}

final class _Cancel extends _Command {
  const _Cancel(this.id);
  final int id;
}

final class _Close extends _Command {
  const _Close(this.documentId);
  final int documentId;
}

void _workerMain((SendPort, SendPort) ports) {
  final (setup, responses) = ports;
  final commands = ReceivePort('djvu-commands');
  setup.send(commands.sendPort);
  final state = _WorkerState(responses);
  commands.listen((message) => state.handle(message! as _Command));
}

final class _WorkerState {
  _WorkerState(this._responses);

  final SendPort _responses;
  final Map<int, Pointer<DjvuDocHandle>> _documents = {};
  final LinkedHashMap<int, _Render> _queue = LinkedHashMap();
  var _nextDocumentId = 0;
  var _draining = false;

  /// Replies to every command that expects an answer, even when the
  /// decoder throws (a missing native library throws on the first call),
  /// so the UI never waits forever.
  void handle(_Command command) {
    try {
      _handle(command);
    } catch (error) {
      final id = switch (command) {
        _Open(:final id) || _Render(:final id) => id,
        _Cancel() || _Close() => null,
      };
      if (id != null) _responses.send((id, _WorkerFailure('$error')));
    }
  }

  void _handle(_Command command) {
    switch (command) {
      case _Open(:final id, :final path):
        _responses.send((id, _open(path)));
      case _Render():
        _queue[command.id] = command;
        _drain();
      case _Cancel(:final id):
        if (_queue.remove(id) != null) _responses.send((id, null));
      case _Close(:final documentId):
        final dropped = _queue.values
            .where((render) => render.documentId == documentId)
            .map((render) => render.id)
            .toList();
        for (final id in dropped) {
          _queue.remove(id);
          _responses.send((id, null));
        }
        final handle = _documents.remove(documentId);
        if (handle != null) rdjvuClose(handle);
    }
  }

  Object? _open(String path) {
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

    final id = _nextDocumentId++;
    _documents[id] = handle;
    return DjvuOpenedDocument(
      id: id,
      pageSizes: pageSizes,
      outlineJson: outlineJson,
    );
  }

  /// Renders one queued page per event-loop turn, so cancellations and newer
  /// requests that arrived meanwhile are seen before the next decode.
  Future<void> _drain() async {
    if (_draining) return;
    _draining = true;
    try {
      while (_queue.isNotEmpty) {
        await Future<void>.delayed(Duration.zero);
        if (_queue.isEmpty) break;
        final render = _queue.remove(_queue.keys.last)!;
        Object? result;
        try {
          result = _render(render);
        } catch (error) {
          result = _WorkerFailure('$error');
        }
        _responses.send((render.id, result));
      }
    } finally {
      _draining = false;
    }
  }

  Object? _render(_Render render) {
    final handle = _documents[render.documentId];
    if (handle == null) return null;
    final pixmap = rdjvuRender(handle, render.pageIndex, render.width);
    if (pixmap == nullptr) return null;
    try {
      final width = rdjvuPixmapWidth(pixmap);
      final height = rdjvuPixmapHeight(pixmap);
      final pixels = rdjvuPixmapData(pixmap).asTypedList(width * height * 4);
      return (width, height, TransferableTypedData.fromList([pixels]));
    } finally {
      rdjvuPixmapFree(pixmap);
    }
  }
}
