import '../../models/library_book.dart';
import '../../models/library_format.dart';
import '../../models/library_query.dart';
import '../../network/network_client.dart';
import '../library_api.dart';

/// Internet Archive (archive.org): public-domain and openly licensed texts
/// in PDF, DjVu and DOCX.
///
/// * Search — `advancedsearch.php` (Solr), no key.
/// * Files — `metadata/{id}`, then `download/{id}/{name}`.
///
/// Items lent through Controlled Digital Lending need an account, so they
/// are excluded in the query (`access-restricted-item`) and again when
/// listing files.
class InternetArchiveLibraryApi implements LibraryApi {
  InternetArchiveLibraryApi(this._network);

  static const apiId = 'internet_archive';
  static const pageSize = 24;

  static const _host = 'archive.org';

  // Exact values of the item `format` field. Solr matches `format:` loosely
  // (`DjVu` also hits `Djvu XML`), so results are re-checked against these.
  static const _pdfFormats = {
    'Text PDF',
    'PDF',
    'Additional Text PDF',
    'Image Container PDF',
  };
  static const _djvuFormat = 'DjVu';
  static const _wordFormats = {'Word Document', 'Microsoft Word'};

  final NetworkClient _network;

  @override
  String get id => apiId;

  @override
  String get label => 'Internet Archive';

  @override
  Set<LibraryFormat> get formats => LibraryFormat.values.toSet();

  @override
  Future<LibraryApiPage> search(
    String text, {
    LibrarySearchField field = LibrarySearchField.all,
    required Set<LibraryFormat> formats,
    required int page,
  }) async {
    final json = await _network.getJson(
      searchUrl(text, formats, page, field: field),
    );
    final response = _map(_map(json)['response']);
    final total = _int(response['numFound']) ?? 0;
    final docs = response['docs'];

    return LibraryApiPage(
      books: [
        if (docs is List)
          for (final doc in docs.whereType<Map<String, Object?>>())
            if (_book(doc) case final book?
                when book.formats.any(formats.contains))
              book,
      ],
      hasMore: (page + 1) * pageSize < total,
    );
  }

  static Uri searchUrl(
    String text,
    Set<LibraryFormat> formats,
    int page, {
    LibrarySearchField field = LibrarySearchField.all,
  }) {
    String inField(String name) => text
        .trim()
        .split(RegExp(r'\s+'))
        .map((word) => '$name:"${escapeQuery(word)}"')
        .join(' AND ');

    final formatClause = [
      for (final format in LibraryFormat.values)
        if (formats.contains(format))
          switch (format) {
            LibraryFormat.pdf => 'format:"Text PDF" OR format:PDF',
            LibraryFormat.djvu => 'format:DjVu',
            LibraryFormat.docx => 'format:"Word Document"',
          },
    ].join(' OR ');

    return Uri.https(_host, '/advancedsearch.php', {
      'q':
          '(${switch (field) {
            LibrarySearchField.all => escapeQuery(text),
            LibrarySearchField.author => inField('creator'),
            LibrarySearchField.title => inField('title'),
          }}) AND mediatype:texts '
          'AND NOT access-restricted-item:true AND ($formatClause)',
      'fl[]': const [
        'identifier',
        'title',
        'creator',
        'year',
        'language',
        'format',
      ],
      'rows': '$pageSize',
      'page': '${page + 1}',
      'output': 'json',
    });
  }

  /// Escapes Lucene/Solr syntax so user input is searched as plain words.
  static String escapeQuery(String text) => text.trim().replaceAllMapped(
    RegExp(r'[+\-&|!(){}\[\]^"~*?:\\/]'),
    (match) => '\\${match[0]}',
  );

  @override
  Future<List<LibraryFile>> files(LibraryBook book) async {
    final json = _map(
      await _network.getJson(
        Uri(scheme: 'https', host: _host, pathSegments: ['metadata', book.id]),
      ),
    );
    final metadata = _map(json['metadata']);
    final entries = json['files'];
    if (json['is_dark'] == true ||
        '${metadata['access-restricted-item']}' == 'true' ||
        entries is! List) {
      return const [];
    }

    final files = <LibraryFile>[
      for (final entry in entries.whereType<Map<String, Object?>>())
        ?_file(book.id, entry),
    ];
    files.sort((a, b) => a.format.index.compareTo(b.format.index));
    return files;
  }

  static LibraryFile? _file(String identifier, Map<String, Object?> entry) {
    final path = _string(entry['name']);
    if (path == null || '${entry['private']}' == 'true') return null;
    final format = _fileFormat(path, _string(entry['format']) ?? '');
    if (format == null) return null;

    return LibraryFile(
      name: path.split('/').last,
      format: format,
      url: Uri(
        scheme: 'https',
        host: _host,
        pathSegments: ['download', identifier, ...path.split('/')],
      ),
      sizeBytes: _int(entry['size']),
    );
  }

  static LibraryFormat? _fileFormat(String name, String format) {
    final lower = name.toLowerCase();
    if (_pdfFormats.contains(format) && lower.endsWith('.pdf')) {
      return LibraryFormat.pdf;
    }
    if (format == _djvuFormat && lower.endsWith('.djvu')) {
      return LibraryFormat.djvu;
    }
    // "Word Document" also covers legacy .doc, which the app can't open.
    if (_wordFormats.contains(format) && lower.endsWith('.docx')) {
      return LibraryFormat.docx;
    }
    return null;
  }

  LibraryBook? _book(Map<String, Object?> doc) {
    final identifier = _string(doc['identifier']);
    if (identifier == null) return null;
    final itemFormats = _strings(doc['format']).toSet();

    return LibraryBook(
      apiId: id,
      id: identifier,
      title: _string(doc['title']) ?? identifier,
      authors: _strings(doc['creator']),
      year: _string(doc['year']),
      language: _string(doc['language']),
      coverUrl: Uri(
        scheme: 'https',
        host: _host,
        pathSegments: ['services', 'img', identifier],
      ),
      formats: {
        if (itemFormats.any(_pdfFormats.contains)) LibraryFormat.pdf,
        if (itemFormats.contains(_djvuFormat)) LibraryFormat.djvu,
        if (itemFormats.any(_wordFormats.contains)) LibraryFormat.docx,
      },
    );
  }

  static Map<String, Object?> _map(Object? value) =>
      value is Map<String, Object?> ? value : const {};

  /// Solr returns single values as a string and repeated ones as a list.
  static String? _string(Object? value) => switch (value) {
    final String text when text.trim().isNotEmpty => text.trim(),
    final num number => '$number',
    [final first, ...] => _string(first),
    _ => null,
  };

  static List<String> _strings(Object? value) => switch (value) {
    final List<Object?> list => [for (final item in list) ?_string(item)],
    _ => [?_string(value)],
  };

  static int? _int(Object? value) => switch (value) {
    final int number => number,
    final String text => int.tryParse(text),
    _ => null,
  };
}
