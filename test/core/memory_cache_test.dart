import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/storage/memory_cache.dart';

void main() {
  var now = DateTime(2026);
  setUp(() => now = DateTime(2026));

  TtlMemoryCache<String, int> cache({int maxEntries = 10}) => TtlMemoryCache(
    ttl: const Duration(minutes: 10),
    maxEntries: maxEntries,
    clock: () => now,
  );

  test('returns values until they expire', () {
    final c = cache()..put('a', 1);

    now = now.add(const Duration(minutes: 9, seconds: 59));
    expect(c.get('a'), 1);

    now = now.add(const Duration(seconds: 1));
    expect(c.get('a'), isNull);
    expect(c.length, 0);
  });

  test('evicts the least recently used entry when full', () {
    final c = cache(maxEntries: 2)
      ..put('a', 1)
      ..put('b', 2);
    expect(c.get('a'), 1); // "b" is now the oldest
    c.put('c', 3);

    expect(c.get('b'), isNull);
    expect(c.get('a'), 1);
    expect(c.get('c'), 3);
  });

  test('re-putting refreshes the expiry', () {
    final c = cache()..put('a', 1);
    now = now.add(const Duration(minutes: 8));
    c.put('a', 2);
    now = now.add(const Duration(minutes: 8));

    expect(c.get('a'), 2);
  });

  test('clear empties it', () {
    final c = cache()
      ..put('a', 1)
      ..put('b', 2);
    expect(c.length, 2);

    c.clear();

    expect(c.length, 0);
    expect(c.get('a'), isNull);
  });
}
