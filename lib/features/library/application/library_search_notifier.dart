import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/library_book.dart';
import '../data/models/library_query.dart';
import 'library_providers.dart';

enum LibrarySearchStatus { idle, loading, ready, loadingMore, failed }

class LibrarySearchState {
  const LibrarySearchState({
    this.query = const LibraryQuery(),
    this.status = LibrarySearchStatus.idle,
    this.books = const [],
    this.hasMore = false,
    this.failedApis = const {},
    this.error,
  });

  /// The query the results belong to (the last submitted one).
  final LibraryQuery query;
  final LibrarySearchStatus status;
  final List<LibraryBook> books;
  final bool hasMore;

  /// APIs that did not answer for this search; results may be incomplete.
  final Set<String> failedApis;

  /// Set when [status] is [LibrarySearchStatus.failed], or when loading the
  /// next page failed (the loaded books stay).
  final Object? error;

  LibrarySearchState copyWith({
    LibrarySearchStatus? status,
    List<LibraryBook>? books,
    bool? hasMore,
    Set<String>? failedApis,
    Object? error,
  }) => LibrarySearchState(
    query: query,
    status: status ?? this.status,
    books: books ?? this.books,
    hasMore: hasMore ?? this.hasMore,
    failedApis: failedApis ?? this.failedApis,
    error: error,
  );
}

/// Runs searches against [libraryRepositoryProvider] and pages through the
/// aggregated results. A newer search makes older in-flight responses stale.
class LibrarySearchNotifier extends Notifier<LibrarySearchState> {
  int _generation = 0;
  int _page = 0;
  Set<String> _exhausted = const {};

  @override
  LibrarySearchState build() => const LibrarySearchState();

  Future<void> search(LibraryQuery query) async {
    final generation = ++_generation;
    _page = 0;
    _exhausted = const {};
    if (query.isBlank) {
      state = LibrarySearchState(query: query);
      return;
    }

    state = LibrarySearchState(
      query: query,
      status: LibrarySearchStatus.loading,
    );
    try {
      final page = await ref.read(libraryRepositoryProvider).search(query);
      if (!ref.mounted || generation != _generation) return;
      _exhausted = page.exhaustedApis;
      state = state.copyWith(
        status: LibrarySearchStatus.ready,
        books: page.books,
        hasMore: _hasMoreFor(query),
        failedApis: page.failedApis,
      );
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      state = state.copyWith(status: LibrarySearchStatus.failed, error: error);
    }
  }

  Future<void> loadMore() async {
    if (state.status != LibrarySearchStatus.ready || !state.hasMore) return;
    final generation = _generation;
    final query = state.query;
    state = state.copyWith(status: LibrarySearchStatus.loadingMore);

    try {
      final page = await ref
          .read(libraryRepositoryProvider)
          .search(query, page: _page + 1, skip: _exhausted);
      if (!ref.mounted || generation != _generation) return;
      _page++;
      _exhausted = page.exhaustedApis;
      final seen = {for (final book in state.books) book.key};
      state = state.copyWith(
        status: LibrarySearchStatus.ready,
        books: [
          ...state.books,
          ...page.books.where((book) => seen.add(book.key)),
        ],
        hasMore: _hasMoreFor(query),
        failedApis: {...state.failedApis, ...page.failedApis},
      );
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      // Keep what is loaded; the list offers to try the next page again.
      state = state.copyWith(status: LibrarySearchStatus.ready, error: error);
    }
  }

  Future<void> retry() => switch (state.status) {
    LibrarySearchStatus.failed => search(state.query),
    _ => loadMore(),
  };

  bool _hasMoreFor(LibraryQuery query) {
    final apis = ref.read(libraryRepositoryProvider).apis;
    return apis.any(
      (api) =>
          (query.apis.isEmpty || query.apis.contains(api.id)) &&
          api.formats.any(query.effectiveFormats.contains) &&
          !_exhausted.contains(api.id),
    );
  }
}

final librarySearchProvider =
    NotifierProvider<LibrarySearchNotifier, LibrarySearchState>(
      LibrarySearchNotifier.new,
    );

/// The query being edited (text field + filter chips), submitted to
/// [librarySearchProvider] on search.
class LibraryQueryNotifier extends Notifier<LibraryQuery> {
  @override
  LibraryQuery build() => const LibraryQuery();

  void update(LibraryQuery query) => state = query;
}

final libraryQueryProvider =
    NotifierProvider<LibraryQueryNotifier, LibraryQuery>(
      LibraryQueryNotifier.new,
    );
