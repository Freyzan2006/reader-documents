import 'package:flutter/foundation.dart';

import 'djvu_worker.dart';

/// App-lifetime decoder isolates, spawned on first use. The viewer and list
/// thumbnails get separate isolates so a screen full of thumbnails never
/// delays the page being read.
abstract final class DjvuWorkers {
  static Future<DjvuWorker>? _viewer;
  static Future<DjvuWorker>? _thumbnails;
  static final List<DjvuWorker> _spawned = [];

  static Future<DjvuWorker> get viewer => _viewer ??= _spawn('djvu-viewer');

  static Future<DjvuWorker> get thumbnails =>
      _thumbnails ??= _spawn('djvu-thumbnails');

  static Future<DjvuWorker> _spawn(String name) async {
    final worker = await DjvuWorker.spawn(debugName: name);
    _spawned.add(worker);
    return worker;
  }

  /// Stops every isolate; the next use spawns fresh ones. Tests call this
  /// because an isolate's replies are delivered in the zone that spawned it,
  /// and each widget test runs in its own zone. Synchronous on purpose: a
  /// widget test's tear-down cannot await real asynchronous work.
  @visibleForTesting
  static void reset() {
    for (final worker in _spawned) {
      worker.dispose();
    }
    _spawned.clear();
    _viewer = _thumbnails = null;
  }
}
