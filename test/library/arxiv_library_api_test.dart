import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/library/data/api/arxiv/arxiv_library_api.dart';
import 'package:reader_documents/features/library/data/models/library_format.dart';
import 'package:reader_documents/features/library/data/models/library_query.dart';

import 'library_fakes.dart';

const _feed = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom"
      xmlns:opensearch="http://a9.com/-/spec/opensearch/1.1/">
  <opensearch:totalResults>45</opensearch:totalResults>
  <entry>
    <id>http://arxiv.org/abs/1903.11170v2</id>
    <title>Minimal
      Braces</title>
    <published>2019-03-26T21:55:59Z</published>
    <author><name>Phelipe A. Fabres</name></author>
    <author><name>Nishad Kothari</name></author>
  </entry>
  <entry>
    <id>http://arxiv.org/abs/math/0211159v1</id>
    <title>Old style id</title>
  </entry>
</feed>''';

void main() {
  test('builds field-specific queries for author and title', () {
    expect(
      ArxivLibraryApi.searchUrl(
        'Stanislaw Lem',
        0,
        field: LibrarySearchField.author,
      )!.queryParameters['search_query'],
      'au:Stanislaw AND au:Lem',
    );
    expect(
      ArxivLibraryApi.searchUrl(
        'Solaris',
        0,
        field: LibrarySearchField.title,
      )!.queryParameters['search_query'],
      'ti:Solaris',
    );
  });

  test('builds an AND query of sanitised words', () {
    final url = ArxivLibraryApi.searchUrl('graph "theory" (2020)', 2)!;
    expect(
      url.queryParameters['search_query'],
      'all:graph AND all:theory AND all:2020',
    );
    expect(url.queryParameters['start'], '${2 * ArxivLibraryApi.pageSize}');
    expect(ArxivLibraryApi.searchUrl('"" ()', 0), isNull);
  });

  test('parses the Atom feed', () async {
    final network = FakeNetworkClient(
      text: {'export.arxiv.org/api/query': _feed},
    );
    final api = ArxivLibraryApi(network, minInterval: Duration.zero);

    final page = await api.search(
      'braces',
      formats: {LibraryFormat.pdf},
      page: 0,
    );

    expect(page.books.map((book) => book.id), [
      '1903.11170v2',
      'math/0211159v1',
    ]);
    final first = page.books.first;
    expect(first.title, 'Minimal Braces');
    expect(first.authors, ['Phelipe A. Fabres', 'Nishad Kothari']);
    expect(first.year, '2019');
    expect(first.formats, {LibraryFormat.pdf});
    expect(page.hasMore, isTrue);
  });

  test('offers the paper PDF', () async {
    final api = ArxivLibraryApi(FakeNetworkClient());
    final files = await api.files(book('arxiv', 'math/0211159v1'));

    expect(files.single.url.toString(), 'https://arxiv.org/pdf/math/0211159v1');
    expect(files.single.name, 'math_0211159v1.pdf');
  });

  test('skips the request when nothing is searchable', () async {
    final network = FakeNetworkClient();
    final page = await ArxivLibraryApi(network)
        .search('!!!', formats: {LibraryFormat.pdf}, page: 0);

    expect(page.books, isEmpty);
    expect(network.requests, isEmpty);
  });
}
