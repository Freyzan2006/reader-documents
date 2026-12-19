import '../models/library_book.dart';
import '../models/library_format.dart';
import '../models/library_query.dart';

/// One public, key-less book API. The app never uses an API directly —
/// `LibraryRepository` aggregates them, so adding a source means writing a
/// [LibraryApi] and registering it in `libraryApisProvider`.
///
/// Implementations reach the network only through `NetworkClient`.
abstract interface class LibraryApi {
  /// Stable id, stored in [LibraryBook.apiId].
  String get id;

  /// Human-readable name shown in filters and on result cards.
  String get label;

  /// Formats this API can ever deliver; the repository skips it when a
  /// query asks for none of them.
  Set<LibraryFormat> get formats;

  /// Searches page [page] (0-based) for [text], restricted to [formats]
  /// (always a non-empty subset of [LibraryApi.formats]).
  Future<LibraryApiPage> search(
    String text, {
    LibrarySearchField field = LibrarySearchField.all,
    required Set<LibraryFormat> formats,
    required int page,
  });

  /// Downloadable files of [book], in the order to offer them.
  Future<List<LibraryFile>> files(LibraryBook book);
}
