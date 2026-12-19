import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/storage/app_cache.dart';
import 'package:reader_documents/core/storage/memory_cache.dart';
import 'package:reader_documents/features/monitoring/application/cache_commands.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/monitoring/presentation/monitoring_screen.dart';

import '../helpers/test_app.dart';

class _FakeCache implements AppCache {
  _FakeCache(this.bytes);

  int bytes;

  @override
  Future<int> size() async => bytes;

  @override
  Future<int> clear() async {
    final freed = bytes;
    bytes = 0;
    return freed;
  }
}

class _FakeMemoryCache implements MemoryCache {
  _FakeMemoryCache(this.length);

  @override
  int length;

  @override
  void clear() => length = 0;
}

Future<void> _pump(
  WidgetTester tester,
  AppCache cache, {
  MemoryCache? memory,
}) => pumpTestApp(
  tester,
  ProviderScope(
    overrides: [
      documentsProvider.overrideWith(TestDocumentsNotifier.new),
      appCacheProvider.overrideWithValue(cache),
      memoryCachesProvider.overrideWithValue([memory ?? _FakeMemoryCache(0)]),
    ],
    child: const MonitoringScreen(),
  ),
);

void main() {
  testWidgets('clear cache shows the size, empties the cache and reports it', (
    tester,
  ) async {
    final cache = _FakeCache(2048);
    await _pump(tester, cache);
    await tester.pumpAndSettle();

    expect(find.text('Cache'), findsOneWidget);
    expect(find.textContaining('2.0 KB'), findsWidgets);

    await tester.ensureVisible(find.text('Clear'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();

    expect(cache.bytes, 0);
    expect(find.text('Cache cleared · 2.0 KB freed'), findsOneWidget);
    expect(find.text('2.0 KB'), findsNothing);
  });

  testWidgets('clearing an empty cache says so', (tester) async {
    await _pump(tester, _FakeCache(0));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cache'));
    await tester.pumpAndSettle();

    expect(find.text('Cache is already empty'), findsOneWidget);
  });

  testWidgets('clearing also empties the Library search cache', (tester) async {
    final memory = _FakeMemoryCache(5);
    await _pump(tester, _FakeCache(0), memory: memory);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Previews, temporary files, search'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cache'));
    await tester.pumpAndSettle();

    expect(memory.length, 0);
    expect(find.text('Cache cleared'), findsOneWidget);
  });
}
