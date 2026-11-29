import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/library/application/library_providers.dart';
import 'package:reader_documents/features/library/application/library_search_notifier.dart';
import 'package:reader_documents/features/library/data/models/library_query.dart';
import 'package:reader_documents/features/library/data/network/network_client.dart';

import 'library_fakes.dart';

void main() {
  ProviderContainer container(FakeLibraryRepository repository) {
    final container = ProviderContainer(
      overrides: [libraryRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    return container;
  }

  const query = LibraryQuery(text: 'tolstoy');

  test('searches, then pages until every API is exhausted', () async {
    final repository = FakeLibraryRepository(
      pages: [
        LibraryPage(
          books: [book('a', '1'), book('b', '1')],
          exhaustedApis: {'b'},
        ),
        LibraryPage(
          books: [book('a', '1'), book('a', '2')],
          exhaustedApis: {'a', 'b'},
        ),
      ],
    );
    final c = container(repository);
    final notifier = c.read(librarySearchProvider.notifier);

    await notifier.search(query);
    var state = c.read(librarySearchProvider);
    expect(state.status, LibrarySearchStatus.ready);
    expect(state.books.map((book) => book.key), ['a:1', 'b:1']);
    expect(state.hasMore, isTrue);

    await notifier.loadMore();
    state = c.read(librarySearchProvider);
    expect(state.books.map((book) => book.key), ['a:1', 'b:1', 'a:2']);
    expect(state.hasMore, isFalse);
    expect(repository.searches.map((search) => search.page), [0, 1]);

    await notifier.loadMore();
    expect(repository.searches, hasLength(2));
  });

  test('a newer search wins over a slower older one', () async {
    final repository = FakeLibraryRepository(
      pages: [
        LibraryPage(books: [book('a', '1')], exhaustedApis: {'a', 'b'}),
      ],
    )..gate = Completer<void>();
    final c = container(repository);
    final notifier = c.read(librarySearchProvider.notifier);

    final older = notifier.search(query);
    final newer = notifier.search(const LibraryQuery(text: 'chekhov'));
    repository.gate!.complete();
    await Future.wait([older, newer]);

    expect(c.read(librarySearchProvider).query.text, 'chekhov');
  });

  test('a failed search can be retried', () async {
    final repository = FakeLibraryRepository(
      searchError: const NetworkException('offline'),
      pages: [
        LibraryPage(books: [book('a', '1')], exhaustedApis: {'a', 'b'}),
      ],
    );
    final c = container(repository);
    final notifier = c.read(librarySearchProvider.notifier);

    await notifier.search(query);
    expect(c.read(librarySearchProvider).status, LibrarySearchStatus.failed);

    repository.searchError = null;
    await notifier.retry();
    expect(c.read(librarySearchProvider).books, hasLength(1));
  });

  test('a blank query resets to idle without a request', () async {
    final repository = FakeLibraryRepository();
    final c = container(repository);

    await c.read(librarySearchProvider.notifier).search(const LibraryQuery());

    expect(c.read(librarySearchProvider).status, LibrarySearchStatus.idle);
    expect(repository.searches, isEmpty);
  });
}
