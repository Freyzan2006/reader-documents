import 'library_format.dart';

/// A search result from one [LibraryApi]. Identity is api + id, so the same
/// book found again compares equal.
class LibraryBook {
  const LibraryBook({
    required this.apiId,
    required this.id,
    required this.title,
    this.authors = const [],
    this.year,
    this.language,
    this.coverUrl,
    this.formats = const {},
  });

  /// Id of the [LibraryApi] that found this book.
  final String apiId;
  final String id;
  final String title;
  final List<String> authors;
  final String? year;
  final String? language;
  final Uri? coverUrl;

  /// Formats the API reports for this book. Downloadable files are resolved
  /// on demand by `LibraryRepository.files`.
  final Set<LibraryFormat> formats;

  String get key => '$apiId:$id';

  @override
  bool operator ==(Object other) =>
      other is LibraryBook && other.apiId == apiId && other.id == id;

  @override
  int get hashCode => Object.hash(apiId, id);
}

/// A single downloadable file of a [LibraryBook].
class LibraryFile {
  const LibraryFile({
    required this.name,
    required this.format,
    required this.url,
    this.sizeBytes,
  });

  final String name;
  final LibraryFormat format;
  final Uri url;
  final int? sizeBytes;

  String get key => url.toString();
}
