import 'dart:collection';

/// An in-memory cache that can be measured and emptied without knowing what
/// it holds — what "Clear cache" in Settings needs.
abstract interface class MemoryCache {
  /// Live (not expired) entries.
  int get length;

  void clear();
}

/// [MemoryCache] whose entries expire [ttl] after being stored. Holds at
/// most [maxEntries]; when full, the least recently used entry goes.
final class TtlMemoryCache<K, V> implements MemoryCache {
  TtlMemoryCache({
    required this.ttl,
    this.maxEntries = 100,
    DateTime Function()? clock,
  }) : assert(maxEntries > 0),
       _clock = clock ?? DateTime.now;

  final Duration ttl;
  final int maxEntries;
  final DateTime Function() _clock;

  // Insertion order doubles as recency order: reads re-insert the entry.
  final LinkedHashMap<K, ({V value, DateTime expiresAt})> _entries =
      LinkedHashMap();

  /// The cached value, or `null` when missing or expired.
  V? get(K key) {
    final entry = _entries.remove(key);
    if (entry == null) return null;
    if (!_clock().isBefore(entry.expiresAt)) return null;
    _entries[key] = entry;
    return entry.value;
  }

  void put(K key, V value) {
    _entries.remove(key);
    _entries[key] = (value: value, expiresAt: _clock().add(ttl));
    while (_entries.length > maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }

  @override
  int get length {
    final now = _clock();
    _entries.removeWhere((_, entry) => !now.isBefore(entry.expiresAt));
    return _entries.length;
  }

  @override
  void clear() => _entries.clear();
}
