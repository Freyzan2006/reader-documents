import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/library/data/models/library_book.dart';
import 'package:reader_documents/features/library/data/models/library_format.dart';
import 'package:reader_documents/features/library/data/models/library_query.dart';
import 'package:reader_documents/features/library/data/network/network_client.dart';
import 'package:reader_documents/features/library/data/repositories/cached_library_repository.dart';

import 'library_fakes.dart';

void main() {
  var now = DateTime(2026);
  late FakeLibraryRepository inner;
  late CachedLibraryRepository cached;

  const page = LibraryPage(books: [], exhaustedApis: {'a', 'b'});
  final file = LibraryFile(
    name: 'war.pdf',
    format: LibraryFormat.pdf,
    url: Uri.parse('https://example.org/war.pdf'),
  );

  setUp(() {
    now = DateTime(2026);
    inner = FakeLibraryRepository(pages: [page], fileList: [file]);
    cached = CachedLibraryRepository(
      inner,
      searchTtl: const Duration(minutes: 10),
      filesTtl: const Duration(minutes: 30),
      clock: () => now,
    );
  });

  test('repeats a search from memory, ignoring case and spaces', () async {
    await cached.search(const LibraryQuery(text: 'Tolstoy'));
    await cached.search(const LibraryQuery(text: '  tolstoy '));

    expect(inner.searches, hasLength(1));
    expect(cached.length, 1);
  });

  test(
    'different fields, filters, pages or skipped APIs are different entries',
    () async {
      await cached.search(const LibraryQuery(text: 'x'));
      await cached.search(
        const LibraryQuery(text: 'x', formats: {LibraryFormat.djvu}),
      );
      await cached.search(
        const LibraryQuery(text: 'x', field: LibrarySearchField.author),
      );
      await cached.search(const LibraryQuery(text: 'x'), page: 1);
      await cached.search(const LibraryQuery(text: 'x'), page: 1, skip: {'a'});

      expect(inner.searches, hasLength(5));
    },
  );

  test('asks again once the TTL has passed', () async {
    await cached.search(const LibraryQuery(text: 'x'));
    now = now.add(const Duration(minutes: 10));
    await cached.search(const LibraryQuery(text: 'x'));

    expect(inner.searches, hasLength(2));
  });

  test('does not cache partial results or errors', () async {
    final partial = FakeLibraryRepository(
      pages: [
        LibraryPage(
          books: [book('a', '1')],
          exhaustedApis: const {'b'},
          failedApis: const {'b'},
        ),
      ],
    );
    final c = CachedLibraryRepository(partial);
    await c.search(const LibraryQuery(text: 'x'));
    await c.search(const LibraryQuery(text: 'x'));
    expect(partial.searches, hasLength(2));

    inner.searchError = const NetworkException('offline');
    await expectLater(
      cached.search(const LibraryQuery(text: 'y')),
      throwsA(isA<NetworkException>()),
    );
    inner.searchError = null;
    await cached.search(const LibraryQuery(text: 'y'));
    expect(inner.searches, hasLength(2));
  });

  test('identical requests in flight share one call', () async {
    inner.gate = Completer<void>();
    final first = cached.search(const LibraryQuery(text: 'x'));
    final second = cached.search(const LibraryQuery(text: 'X'));
    inner.gate!.complete();

    expect(identical(await first, await second), isTrue);
    expect(inner.searches, hasLength(1));
  });

  test('caches file lists per book', () async {
    var calls = 0;
    final counting = _CountingFiles(inner, () => calls++);
    final c = CachedLibraryRepository(counting);

    await c.files(book('a', '1'));
    await c.files(book('a', '1'));
    await c.files(book('a', '2'));

    expect(calls, 2);
  });

  test('clear empties it and in-flight results do not refill it', () async {
    await cached.search(const LibraryQuery(text: 'x'));
    inner.gate = Completer<void>();
    final pending = cached.search(const LibraryQuery(text: 'y'));

    cached.clear();
    inner.gate!.complete();
    await pending;

    expect(cached.length, 0);
    inner.gate = null;
    await cached.search(const LibraryQuery(text: 'x'));
    expect(inner.searches, hasLength(3));
  });
}

class _CountingFiles extends FakeLibraryRepository {
  _CountingFiles(this._inner, this._onCall);

  final FakeLibraryRepository _inner;
  final void Function() _onCall;

  @override
  Future<List<LibraryFile>> files(LibraryBook book) {
    _onCall();
    return _inner.files(book);
  }
}
