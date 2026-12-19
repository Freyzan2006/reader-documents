import 'package:xml/xml.dart';

import '../../models/library_book.dart';
import '../../models/library_format.dart';
import '../../models/library_query.dart';
import '../../network/network_client.dart';
import '../library_api.dart';

/// arXiv: open-access scientific papers and preprints, PDF only.
///
/// * Search — `export.arxiv.org/api/query` (Atom feed), no key.
/// * Files — every entry has exactly one PDF at `arxiv.org/pdf/{id}`.
///
/// arXiv asks API clients for at most one request every three seconds, so
/// searches are spaced out by [minInterval].
class ArxivLibraryApi implements LibraryApi {
  ArxivLibraryApi(
    this._network, {
    this.minInterval = const Duration(seconds: 3),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const apiId = 'arxiv';
  static const pageSize = 20;

  static const _atom = 'http://www.w3.org/2005/Atom';
  static const _openSearch = 'http://a9.com/-/spec/opensearch/1.1/';

  final NetworkClient _network;
  final Duration minInterval;
  final DateTime Function() _clock;
  DateTime? _lastRequest;

  @override
  String get id => apiId;

  @override
  String get label => 'arXiv';

  @override
  Set<LibraryFormat> get formats => const {LibraryFormat.pdf};

  @override
  Future<LibraryApiPage> search(
    String text, {
    LibrarySearchField field = LibrarySearchField.all,
    required Set<LibraryFormat> formats,
    required int page,
  }) async {
    final url = searchUrl(text, page, field: field);
    if (url == null) return LibraryApiPage.empty;
    await _throttle();
    return parseFeed(await _getWithRetry(url), page: page);
  }

  /// arXiv answers bursts with 429/503; one spaced-out retry usually works.
  Future<String> _getWithRetry(Uri url) async {
    try {
      return await _network.getText(url);
    } on NetworkException catch (error) {
      if (error.statusCode != 429 && error.statusCode != 503) rethrow;
      _lastRequest = _clock();
      await _throttle();
      return _network.getText(url);
    }
  }

  /// `null` when [text] has no searchable word left after sanitising.
  static Uri? searchUrl(
    String text,
    int page, {
    LibrarySearchField field = LibrarySearchField.all,
  }) {
    final terms = [
      for (final word in text.split(RegExp(r'\s+')))
        if (word.replaceAll(RegExp(r'[^\p{L}\p{N}._-]', unicode: true), '')
            case final term when term.isNotEmpty)
          term,
    ];
    if (terms.isEmpty) return null;

    return Uri.https('export.arxiv.org', '/api/query', {
      'search_query': terms
          .map(
            (term) =>
                '${switch (field) {
                  LibrarySearchField.all => 'all',
                  LibrarySearchField.author => 'au',
                  LibrarySearchField.title => 'ti',
                }}:$term',
          )
          .join(' AND '),
      'start': '${page * pageSize}',
      'max_results': '$pageSize',
    });
  }

  LibraryApiPage parseFeed(String body, {required int page}) {
    final feed = XmlDocument.parse(body).rootElement;
    final total =
        int.tryParse(
          feed
                  .getElement('totalResults', namespaceUri: _openSearch)
                  ?.innerText
                  .trim() ??
              '',
        ) ??
        0;

    return LibraryApiPage(
      books: [
        for (final entry in feed.findElements('entry', namespaceUri: _atom))
          ?_book(entry),
      ],
      hasMore: (page + 1) * pageSize < total,
    );
  }

  @override
  Future<List<LibraryFile>> files(LibraryBook book) async => [
    LibraryFile(
      name: '${book.id.replaceAll('/', '_')}.pdf',
      format: LibraryFormat.pdf,
      url: Uri(
        scheme: 'https',
        host: 'arxiv.org',
        pathSegments: ['pdf', ...book.id.split('/')],
      ),
    ),
  ];

  LibraryBook? _book(XmlElement entry) {
    final paperId = _paperId(_text(entry, 'id'));
    if (paperId == null) return null;
    final published = _text(entry, 'published');

    return LibraryBook(
      apiId: id,
      id: paperId,
      title: _text(entry, 'title') ?? paperId,
      authors: [
        for (final author in entry.findElements('author', namespaceUri: _atom))
          ?_text(author, 'name'),
      ],
      year: published != null && published.length >= 4
          ? published.substring(0, 4)
          : null,
      formats: const {LibraryFormat.pdf},
    );
  }

  /// Child text with whitespace collapsed, `null` when missing or blank.
  static String? _text(XmlElement parent, String name) {
    final text = parent
        .getElement(name, namespaceUri: _atom)
        ?.innerText
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return text == null || text.isEmpty ? null : text;
  }

  /// `http://arxiv.org/abs/2101.00001v2` → `2101.00001v2`; old-style ids
  /// keep their archive prefix (`math/0211159v1`).
  static String? _paperId(String? url) {
    if (url == null) return null;
    const marker = '/abs/';
    final index = url.indexOf(marker);
    if (index < 0) return null;
    final paperId = url.substring(index + marker.length);
    return paperId.isEmpty ? null : paperId;
  }

  Future<void> _throttle() async {
    final last = _lastRequest;
    if (last != null) {
      final wait = minInterval - _clock().difference(last);
      if (wait > Duration.zero) await Future<void>.delayed(wait);
    }
    _lastRequest = _clock();
  }
}
