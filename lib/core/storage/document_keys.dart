import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

/// How per-document data is keyed: by the document's path relative to the
/// library folder, not its absolute path.
///
/// An absolute path embeds the app package, the Android user profile and
/// the platform's data directory, so data keyed by it is orphaned when any
/// of those change (a backup restored to another profile, a moved data
/// directory). Paths outside the library keep their absolute form.
abstract final class DocumentKeys {
  static String? _root;

  /// Sets the library folder. Until then, keys are the paths themselves.
  static void useRoot(String? root) => _root = root;

  static String keyOf(String path) {
    final root = _root;
    return root != null && p.isWithin(root, path)
        ? p.relative(path, from: root)
        : path;
  }

  static String pathOf(String key) {
    final root = _root;
    return root == null || p.isAbsolute(key) ? key : p.join(root, key);
  }

  /// Rewrites keys saved under an absolute path inside the library to the
  /// relative form. Idempotent: a key already relative is left alone, and an
  /// existing relative key wins over its absolute duplicate.
  static Future<void> migrate(
    SharedPreferences prefs,
    Iterable<String> prefixes,
  ) async {
    final root = _root;
    if (root == null) return;
    for (final key in prefs.getKeys().toList()) {
      for (final prefix in prefixes) {
        if (!key.startsWith(prefix)) continue;
        final path = key.substring(prefix.length);
        if (!p.isAbsolute(path) || !p.isWithin(root, path)) break;
        final relative = '$prefix${keyOf(path)}';
        if (!prefs.containsKey(relative)) {
          await _copy(prefs, prefs.get(key), relative);
        }
        await prefs.remove(key);
        break;
      }
    }
  }

  static Future<void> _copy(
    SharedPreferences prefs,
    Object? value,
    String key,
  ) async {
    switch (value) {
      case String():
        await prefs.setString(key, value);
      case int():
        await prefs.setInt(key, value);
      case double():
        await prefs.setDouble(key, value);
      case bool():
        await prefs.setBool(key, value);
      case List<Object?>():
        await prefs.setStringList(key, value.cast<String>());
    }
  }
}

/// A store holding one value per document, keyed through [DocumentKeys].
abstract interface class DocumentScopedStore {
  String get keyPrefix;

  /// Forgets the value of the document at [documentPath].
  Future<void> clear(String documentPath);
}
