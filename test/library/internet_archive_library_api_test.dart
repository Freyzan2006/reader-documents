import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/library/data/api/internet_archive/internet_archive_library_api.dart';
import 'package:reader_documents/features/library/data/models/library_book.dart';
import 'package:reader_documents/features/library/data/models/library_format.dart';
import 'package:reader_documents/features/library/data/models/library_query.dart';

import 'library_fakes.dart';

const _search = 'archive.org/advancedsearch.php';

Map<String, Object?> _searchResponse(
  List<Map<String, Object?>> docs,
  int total,
) => {
  'response': {'numFound': total, 'start': 0, 'docs': docs},
};

void main() {
  group('search', () {
    test('limits author and title searches to their metadata fields', () {
      final author = InternetArchiveLibraryApi.searchUrl(
        'Антон Чехов',
        {LibraryFormat.pdf},
        0,
        field: LibrarySearchField.author,
      );
      final title = InternetArchiveLibraryApi.searchUrl(
        'Война и мир',
        {LibraryFormat.pdf},
        0,
        field: LibrarySearchField.title,
      );

      expect(
        author.queryParameters['q'],
        contains('creator:"Антон" AND creator:"Чехов"'),
      );
      expect(
        title.queryParameters['q'],
        contains('title:"Война" AND title:"и" AND title:"мир"'),
      );
    });

    test(
      'sends an escaped query restricted to free texts and formats',
      () async {
        final network = FakeNetworkClient(
          json: {_search: _searchResponse([], 0)},
        );
        final api = InternetArchiveLibraryApi(network);

        await api.search(
          'war: peace (1869)',
          formats: {LibraryFormat.pdf},
          page: 1,
        );

        final url = network.requests.single;
        expect(
          url.queryParameters['q'],
          r'(war\: peace \(1869\)) AND mediatype:texts '
          'AND NOT access-restricted-item:true '
          'AND (format:"Text PDF" OR format:PDF)',
        );
        expect(url.queryParameters['page'], '2');
        expect(url.queryParametersAll['fl[]'], contains('format'));
      },
    );

    test('maps docs and re-checks formats exactly', () async {
      final network = FakeNetworkClient(
        json: {
          _search: _searchResponse([
            {
              'identifier': 'voinaimir',
              'title': 'Война и мир',
              'creator': ['Толстой, Лев', 'Tolstoy'],
              'year': 1869,
              'language': 'rus',
              'format': ['Text PDF', 'DjVu', 'Djvu XML'],
            },
            // Solr matched `format:DjVu` on "Djvu XML" only — no real DjVu.
            {
              'identifier': 'xmlonly',
              'title': 'XML only',
              'format': ['Djvu XML', 'DjVuTXT'],
            },
          ], 100),
        },
      );

      final page = await InternetArchiveLibraryApi(network)
          .search('война', formats: {LibraryFormat.djvu}, page: 0);

      final book = page.books.single;
      expect(book.id, 'voinaimir');
      expect(book.title, 'Война и мир');
      expect(book.authors, ['Толстой, Лев', 'Tolstoy']);
      expect(book.year, '1869');
      expect(book.language, 'rus');
      expect(book.formats, {LibraryFormat.pdf, LibraryFormat.djvu});
      expect(
        book.coverUrl.toString(),
        'https://archive.org/services/img/voinaimir',
      );
      expect(page.hasMore, isTrue);
    });

    test('has no more pages once numFound is reached', () async {
      final network = FakeNetworkClient(
        json: {
          _search: _searchResponse([], InternetArchiveLibraryApi.pageSize),
        },
      );
      final page = await InternetArchiveLibraryApi(network)
          .search('x', formats: {LibraryFormat.pdf}, page: 0);
      expect(page.hasMore, isFalse);
    });
  });

  group('files', () {
    const item = LibraryBook(
      apiId: 'internet_archive',
      id: 'item 1',
      title: 'T',
    );

    test('keeps downloadable PDF, DjVu and DOCX files only', () async {
      final network = FakeNetworkClient(
        json: {
          'archive.org/metadata/item%201': {
            'metadata': {'identifier': 'item 1'},
            'files': [
              {'name': 'scan.djvu', 'format': 'DjVu', 'size': '2048'},
              {'name': 'book.pdf', 'format': 'Text PDF', 'size': '1024'},
              {'name': 'notes.doc', 'format': 'Word Document'},
              {'name': 'sub/notes.docx', 'format': 'Word Document'},
              {'name': 'hidden.pdf', 'format': 'Text PDF', 'private': 'true'},
              {'name': 'book_djvu.xml', 'format': 'Djvu XML'},
            ],
          },
        },
      );

      final files = await InternetArchiveLibraryApi(network).files(item);

      expect(files.map((file) => (file.name, file.format)), [
        ('book.pdf', LibraryFormat.pdf),
        ('scan.djvu', LibraryFormat.djvu),
        ('notes.docx', LibraryFormat.docx),
      ]);
      expect(files.first.sizeBytes, 1024);
      expect(
        files.last.url.toString(),
        'https://archive.org/download/item%201/sub/notes.docx',
      );
    });

    test('returns nothing for lending-restricted items', () async {
      final network = FakeNetworkClient(
        json: {
          'archive.org/metadata/item%201': {
            'metadata': {'access-restricted-item': 'true'},
            'files': [
              {'name': 'book.pdf', 'format': 'Text PDF'},
            ],
          },
        },
      );

      expect(await InternetArchiveLibraryApi(network).files(item), isEmpty);
    });
  });
}
