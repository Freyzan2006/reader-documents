import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../api/library_api.dart';
import '../models/library_book.dart';
import '../models/library_format.dart';
import '../models/library_query.dart';
import '../network/network_client.dart';
import 'library_repository.dart';

/// [LibraryRepository] that fans a query out to several [LibraryApi]s,
/// interleaves their results and downloads files through [NetworkClient].
class AggregatedLibraryRepository implements LibraryRepository {
  AggregatedLibraryRepository({
    required List<LibraryApi> apis,
    required this._network,
    required this._downloadDirectory,
  }) : _apis = List.unmodifiable(apis);

  final List<LibraryApi> _apis;
  final NetworkClient _network;
  final Future<Directory> Function() _downloadDirectory;

  @override
  List<LibraryApiInfo> get apis => [
    for (final api in _apis)
      LibraryApiInfo(id: api.id, label: api.label, formats: api.formats),
  ];

  @override
  Future<LibraryPage> search(
    LibraryQuery query, {
    int page = 0,
    Set<String> skip = const {},
  }) async {
    final active = [
      for (final api in _apis)
        if ((query.apis.isEmpty || query.apis.contains(api.id)) &&
            !skip.contains(api.id) &&
            api.formats.any(query.effectiveFormats.contains))
          api,
    ];
    if (query.isBlank || active.isEmpty) {
      return LibraryPage(
        books: const [],
        exhaustedApis: {for (final api in _apis) api.id},
      );
    }

    final outcomes = await Future.wait([
      for (final api in active) _searchOne(api, query, page),
    ]);
    final errors = <String, Object>{
      for (final outcome in outcomes) outcome.api.id: ?outcome.error,
    };
    if (errors.length == active.length) throw LibrarySearchException(errors);

    return LibraryPage(
      books: _interleave([
        for (final outcome in outcomes) outcome.page?.books ?? const [],
      ]),
      // A failed API is dropped for the rest of this search: asking it again
      // on the next page would skip its own first page.
      exhaustedApis: {
        ...skip,
        for (final outcome in outcomes)
          if (outcome.page?.hasMore != true) outcome.api.id,
      },
      failedApis: errors.keys.toSet(),
    );
  }

  @override
  Future<List<LibraryFile>> files(LibraryBook book) =>
      _api(book.apiId).files(book);

  @override
  Future<File> download(
    LibraryBook book,
    LibraryFile file, {
    void Function(double? fraction)? onProgress,
    Future<void>? cancel,
  }) async {
    final directory = await _downloadDirectory();
    final destination = File(p.join(directory.path, fileNameFor(book, file)));
    await _network.download(
      file.url,
      destination,
      onProgress: onProgress,
      cancel: cancel,
    );

    if (!file.format.matchesHeader(await _header(destination))) {
      await destination.delete();
      throw LibraryInvalidFileException(file.format);
    }
    return destination;
  }

  /// `"War and Peace: Vol. 1"` + PDF → `War and Peace Vol. 1.pdf`.
  static String fileNameFor(LibraryBook book, LibraryFile file) {
    String clean(String text) => text
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    var base = clean(book.title);
    if (base.isEmpty) base = clean(p.basenameWithoutExtension(file.name));
    if (base.isEmpty) base = clean(book.id);
    if (base.length > 120) base = base.substring(0, 120).trim();
    return '$base.${file.format.extension}';
  }

  LibraryApi _api(String id) => _apis.firstWhere(
    (api) => api.id == id,
    orElse: () => throw ArgumentError.value(id, 'apiId', 'Unknown API'),
  );

  static Future<_SearchOutcome> _searchOne(
    LibraryApi api,
    LibraryQuery query,
    int page,
  ) async {
    try {
      return _SearchOutcome(
        api,
        page: await api.search(
          query.text.trim(),
          field: query.field,
          formats: api.formats.intersection(query.effectiveFormats),
          page: page,
        ),
      );
    } catch (error) {
      return _SearchOutcome(api, error: error);
    }
  }

  /// Round-robin merge so one API never buries another; duplicates keep
  /// their first position.
  static List<LibraryBook> _interleave(List<List<LibraryBook>> lists) {
    final seen = <String>{};
    final merged = <LibraryBook>[];
    final longest = lists.fold(
      0,
      (n, list) => list.length > n ? list.length : n,
    );
    for (var i = 0; i < longest; i++) {
      for (final list in lists) {
        if (i < list.length && seen.add(list[i].key)) merged.add(list[i]);
      }
    }
    return merged;
  }

  static Future<Uint8List> _header(File file) async {
    final handle = await file.open();
    try {
      return await handle.read(LibraryFormat.headerLength);
    } finally {
      await handle.close();
    }
  }
}

class _SearchOutcome {
  const _SearchOutcome(this.api, {this.page, this.error});

  final LibraryApi api;
  final LibraryApiPage? page;
  final Object? error;
}
