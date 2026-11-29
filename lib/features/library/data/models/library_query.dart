import 'library_book.dart';
import 'library_format.dart';

/// What the user searches for. Empty [formats]/[apis] mean "any".
class LibraryQuery {
  const LibraryQuery({
    this.text = '',
    this.formats = const {},
    this.apis = const {},
  });

  final String text;
  final Set<LibraryFormat> formats;

  /// Ids of the APIs to ask.
  final Set<String> apis;

  bool get isBlank => text.trim().isEmpty;

  /// The formats to search for: the selection, or all of them.
  Set<LibraryFormat> get effectiveFormats =>
      formats.isEmpty ? LibraryFormat.values.toSet() : formats;

  LibraryQuery withText(String value) =>
      LibraryQuery(text: value, formats: formats, apis: apis);

  LibraryQuery toggleFormat(LibraryFormat format) =>
      LibraryQuery(text: text, formats: _toggle(formats, format), apis: apis);

  LibraryQuery toggleApi(String api) =>
      LibraryQuery(text: text, formats: formats, apis: _toggle(apis, api));

  LibraryQuery clearFilters() => LibraryQuery(text: text);

  @override
  bool operator ==(Object other) =>
      other is LibraryQuery &&
      other.text == text &&
      _sameSet(other.formats, formats) &&
      _sameSet(other.apis, apis);

  @override
  int get hashCode => Object.hash(
    text,
    Object.hashAllUnordered(formats),
    Object.hashAllUnordered(apis),
  );

  static Set<T> _toggle<T>(Set<T> set, T value) =>
      set.contains(value) ? ({...set}..remove(value)) : {...set, value};

  static bool _sameSet<T>(Set<T> a, Set<T> b) =>
      a.length == b.length && a.containsAll(b);
}

/// One page of results from a single [LibraryApi].
class LibraryApiPage {
  const LibraryApiPage({required this.books, required this.hasMore});

  static const empty = LibraryApiPage(books: [], hasMore: false);

  final List<LibraryBook> books;
  final bool hasMore;
}

/// One page of results aggregated from every queried API.
class LibraryPage {
  const LibraryPage({
    required this.books,
    required this.exhaustedApis,
    this.failedApis = const {},
  });

  final List<LibraryBook> books;

  /// APIs with nothing left to load; skipped on the next page.
  final Set<String> exhaustedApis;

  /// APIs that errored on this page. Their results are simply missing.
  final Set<String> failedApis;
}
