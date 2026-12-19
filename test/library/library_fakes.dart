import 'dart:async';
import 'dart:io';

import 'package:reader_documents/features/library/data/api/library_api.dart';
import 'package:reader_documents/features/library/data/models/library_book.dart';
import 'package:reader_documents/features/library/data/models/library_format.dart';
import 'package:reader_documents/features/library/data/models/library_query.dart';
import 'package:reader_documents/features/library/data/network/network_client.dart';
import 'package:reader_documents/features/library/data/repositories/library_repository.dart';

/// [NetworkClient] answering from canned responses keyed by URL host+path.
class FakeNetworkClient implements NetworkClient {
  FakeNetworkClient({
    this.json = const {},
    this.text = const {},
    this.files = const {},
  });

  final Map<String, Object?> json;
  final Map<String, String> text;

  /// URL → bytes written by [download].
  final Map<String, List<int>> files;
  final List<Uri> requests = [];

  static String keyOf(Uri url) => '${url.host}${url.path}';

  @override
  Future<Object?> getJson(Uri url) async {
    requests.add(url);
    final key = keyOf(url);
    if (!json.containsKey(key)) throw NetworkException('No fake for $key');
    return json[key];
  }

  @override
  Future<String> getText(Uri url) async {
    requests.add(url);
    return text[keyOf(url)] ??
        (throw NetworkException('No fake for ${keyOf(url)}'));
  }

  @override
  Future<void> download(
    Uri url,
    File destination, {
    void Function(double? fraction)? onProgress,
    Future<void>? cancel,
  }) async {
    requests.add(url);
    final bytes = files[url.toString()];
    if (bytes == null) {
      throw const NetworkException('Not found', statusCode: 404);
    }
    onProgress?.call(0);
    await destination.writeAsBytes(bytes);
    onProgress?.call(1);
  }

  @override
  void close() {}
}

LibraryBook book(String api, String id, {Set<LibraryFormat>? formats}) =>
    LibraryBook(
      apiId: api,
      id: id,
      title: 'Book $id',
      formats: formats ?? const {LibraryFormat.pdf},
    );

/// [LibraryApi] returning scripted pages, or throwing [error].
class FakeLibraryApi implements LibraryApi {
  FakeLibraryApi(
    this.id, {
    this.formats = const {LibraryFormat.pdf},
    this.pages = const [],
    this.error,
    this.fileList = const [],
  });

  @override
  final String id;

  @override
  String get label => 'Fake $id';

  @override
  final Set<LibraryFormat> formats;

  final List<LibraryApiPage> pages;
  final Object? error;
  final List<LibraryFile> fileList;
  final List<({String text, Set<LibraryFormat> formats, int page})> calls = [];

  @override
  Future<LibraryApiPage> search(
    String text, {
    LibrarySearchField field = LibrarySearchField.all,
    required Set<LibraryFormat> formats,
    required int page,
  }) async {
    calls.add((text: text, formats: formats, page: page));
    if (error case final error?) throw error;
    return page < pages.length ? pages[page] : LibraryApiPage.empty;
  }

  @override
  Future<List<LibraryFile>> files(LibraryBook book) async => fileList;
}

/// [LibraryRepository] for application/presentation tests.
class FakeLibraryRepository implements LibraryRepository {
  FakeLibraryRepository({
    this.pages = const [],
    this.fileList = const [],
    this.searchError,
  });

  final List<LibraryPage> pages;
  final List<LibraryFile> fileList;
  Object? searchError;
  final List<({LibraryQuery query, int page})> searches = [];

  /// When set, [search] waits for it — lets a test hold a response.
  Completer<void>? gate;

  @override
  List<LibraryApiInfo> get apis => const [
    LibraryApiInfo(
      id: 'a',
      label: 'Archive A',
      formats: {LibraryFormat.pdf, LibraryFormat.djvu},
    ),
    LibraryApiInfo(id: 'b', label: 'Papers B', formats: {LibraryFormat.pdf}),
  ];

  @override
  Future<LibraryPage> search(
    LibraryQuery query, {
    int page = 0,
    Set<String> skip = const {},
  }) async {
    searches.add((query: query, page: page));
    await gate?.future;
    if (searchError case final error?) throw error;
    return page < pages.length
        ? pages[page]
        : const LibraryPage(books: [], exhaustedApis: {'a', 'b'});
  }

  @override
  Future<List<LibraryFile>> files(LibraryBook book) async => fileList;

  /// Implements [download]; unset means "not expected in this test".
  Future<File> Function(
    LibraryBook book,
    LibraryFile file,
    void Function(double? fraction)? onProgress,
    Future<void>? cancel,
  )?
  onDownload;

  @override
  Future<File> download(
    LibraryBook book,
    LibraryFile file, {
    void Function(double? fraction)? onProgress,
    Future<void>? cancel,
  }) => onDownload == null
      ? throw UnimplementedError()
      : onDownload!(book, file, onProgress, cancel);
}
