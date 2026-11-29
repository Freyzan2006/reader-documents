import 'dart:io';

import '../models/library_book.dart';
import '../models/library_format.dart';
import '../models/library_query.dart';

/// Thrown when every queried API failed, so there is nothing to show.
class LibrarySearchException implements Exception {
  const LibrarySearchException(this.errors);

  /// API id → error.
  final Map<String, Object> errors;

  @override
  String toString() => errors.values.join('; ');
}

/// Thrown when a downloaded file is not what its format promised (an HTML
/// error page, a login wall…).
class LibraryInvalidFileException implements Exception {
  const LibraryInvalidFileException(this.format);

  final LibraryFormat format;

  @override
  String toString() => 'Downloaded file is not a valid ${format.label}';
}

/// Describes an API for filters and result cards, without exposing it.
class LibraryApiInfo {
  const LibraryApiInfo({
    required this.id,
    required this.label,
    required this.formats,
  });

  final String id;
  final String label;
  final Set<LibraryFormat> formats;
}

/// The single entry point to online books. The application layer depends on
/// this interface only — how many APIs stand behind it, and how they reach
/// the network, is an implementation detail.
abstract interface class LibraryRepository {
  /// APIs this repository aggregates, in display order.
  List<LibraryApiInfo> get apis;

  /// Page [page] (0-based) of [query]. APIs in [skip] (exhausted on an
  /// earlier page) are not asked again. Throws [LibrarySearchException]
  /// only when every asked API failed; partial failures are reported in
  /// [LibraryPage.failedApis].
  Future<LibraryPage> search(
    LibraryQuery query, {
    int page = 0,
    Set<String> skip = const {},
  });

  /// Downloadable files of [book].
  Future<List<LibraryFile>> files(LibraryBook book);

  /// Downloads [file] of [book] into a temporary file named after the book
  /// and returns it; the caller moves it into the document library.
  /// Completing [cancel] aborts the transfer.
  Future<File> download(
    LibraryBook book,
    LibraryFile file, {
    void Function(double? fraction)? onProgress,
    Future<void>? cancel,
  });
}
