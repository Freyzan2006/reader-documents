import 'dart:async';
import 'dart:io';

import 'package:quick_actions/quick_actions.dart';

abstract final class DocumentShortcuts {
  static const prefix = 'document:';
  static const maxCount = 4;

  static final QuickActions _actions = QuickActions();
  static final StreamController<String> _opens =
      StreamController<String>.broadcast(sync: true);

  static bool supported = Platform.isAndroid;
  static String? _pendingPath;
  static Future<void>? _initializing;

  static Stream<String> get opened => _opens.stream;

  static String typeFor(String path) => '$prefix$path';

  static String? pathFromType(String type) {
    if (!type.startsWith(prefix)) return null;
    final path = type.substring(prefix.length);
    return path.isEmpty ? null : path;
  }

  static void initialize() {
    if (!supported || _initializing != null) return;
    _initializing = () async {
      try {
        await _actions.initialize(handleType);
      } catch (_) {}
    }();
  }

  static void handleType(String type) {
    final path = pathFromType(type);
    if (path == null) return;
    _pendingPath = path;
    _opens.add(path);
  }

  static String? takePending() {
    final path = _pendingPath;
    _pendingPath = null;
    return path;
  }

  static Future<void> setItems(Iterable<ShortcutItem> items) async {
    if (!supported) return;
    await _initializing;
    final limited = items.take(maxCount).toList();
    try {
      await _actions.setShortcutItems(limited);
    } catch (_) {}
  }
}
