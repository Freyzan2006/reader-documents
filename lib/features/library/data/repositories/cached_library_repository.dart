import 'dart:io';

import 'package:reader_documents/core/storage/memory_cache.dart';

import '../models/library_book.dart';
import '../models/library_query.dart';
import 'library_repository.dart';

/// [LibraryRepository] decorator that keeps search pages and file lists in
/// memory for a while, so going back to a search or reopening a book does
/// not hit the network again.
///
/// * Only complete answers are cached: a page where an API failed, and any
///   error, is fetched again next time.
/// * Identical requests in flight share one network call.
/// * Downloads are passed through untouched.
/// * [clear] (Settings → Clear cache) also drops in-flight results, so a
///   request started before clearing cannot refill the cache.
class CachedLibraryRepository implements LibraryRepository, MemoryCache {
  CachedLibraryRepository(
    this._inner, {
    Duration searchTtl = const Duration(minutes: 10),
    Duration filesTtl = const Duration(minutes: 30),
    int maxSearchPages = 50,
    int maxFileLists = 100,
    DateTime Function()? clock,
  }) : _searches = TtlMemoryCache(
         ttl: searchTtl,
         maxEntries: maxSearchPages,
         clock: clock,
       ),
       _files = TtlMemoryCache(
         ttl: filesTtl,
         maxEntries: maxFileLists,
         clock: clock,
       );

  final LibraryRepository _inner;
  final TtlMemoryCache<String, LibraryPage> _searches;
  final TtlMemoryCache<String, List<LibraryFile>> _files;
  final Map<String, Future<LibraryPage>> _pendingSearches = {};
  final Map<String, Future<List<LibraryFile>>> _pendingFiles = {};

  /// Bumped by [clear]; results of older requests are not stored.
  int _generation = 0;

  @override
  List<LibraryApiInfo> get apis => _inner.apis;

  @override
  Future<LibraryPage> search(
    LibraryQuery query, {
    int page = 0,
    Set<String> skip = const {},
  }) => _cached(
    key: searchKey(query, page: page, skip: skip),
    cache: _searches,
    pending: _pendingSearches,
    load: () => _inner.search(query, page: page, skip: skip),
    cacheable: (result) => result.failedApis.isEmpty,
  );

  @override
  Future<List<LibraryFile>> files(LibraryBook book) => _cached(
    key: book.key,
    cache: _files,
    pending: _pendingFiles,
    load: () => _inner.files(book),
  );

  @override
  Future<File> download(
    LibraryBook book,
    LibraryFile file, {
    void Function(double? fraction)? onProgress,
    Future<void>? cancel,
  }) => _inner.download(book, file, onProgress: onProgress, cancel: cancel);

  @override
  int get length => _searches.length + _files.length;

  @override
  void clear() {
    _generation++;
    _searches.clear();
    _files.clear();
    _pendingSearches.clear();
    _pendingFiles.clear();
  }

  /// Search words are compared trimmed and case-insensitively — the APIs
  /// ignore case too; set order does not matter.
  static String searchKey(
    LibraryQuery query, {
    required int page,
    required Set<String> skip,
  }) {
    String sorted(Iterable<String> values) =>
        (values.toList()..sort()).join(',');
    return [
      query.text.trim().toLowerCase(),
      query.field.name,
      sorted(query.formats.map((format) => format.name)),
      sorted(query.apis),
      '$page',
      sorted(skip),
    ].join('|');
  }

  Future<T> _cached<T>({
    required String key,
    required TtlMemoryCache<String, T> cache,
    required Map<String, Future<T>> pending,
    required Future<T> Function() load,
    bool Function(T result)? cacheable,
  }) {
    final hit = cache.get(key);
    if (hit != null) return Future.value(hit);
    final inFlight = pending[key];
    if (inFlight != null) return inFlight;

    final generation = _generation;
    final request = load().then((result) {
      if (generation == _generation && (cacheable?.call(result) ?? true)) {
        cache.put(key, result);
      }
      return result;
    });
    pending[key] = request;
    request.ignore();
    // Whatever happens, this request stops being "in flight".
    request.whenComplete(() {
      if (identical(pending[key], request)) pending.remove(key);
    }).ignore();
    return request;
  }
}
