import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/library/data/models/library_book.dart';
import 'package:reader_documents/features/library/data/models/library_format.dart';
import 'package:reader_documents/features/library/data/models/library_query.dart';
import 'package:reader_documents/features/library/data/network/network_client.dart';
import 'package:reader_documents/features/library/data/repositories/aggregated_library_repository.dart';
import 'package:reader_documents/features/library/data/repositories/library_repository.dart';

import 'library_fakes.dart';

void main() {
  late Directory temp;

  setUp(() async => temp = await Directory.systemTemp.createTemp('library'));
  tearDown(() => temp.delete(recursive: true));

  AggregatedLibraryRepository repository(
    List<FakeLibraryApi> apis, {
    NetworkClient? network,
  }) => AggregatedLibraryRepository(
    apis: apis,
    network: network ?? FakeNetworkClient(),
    downloadDirectory: () async => temp,
  );

  const query = LibraryQuery(text: '  tolstoy ');

  group('search', () {
    test('interleaves results of every API and drops duplicates', () async {
      final a = FakeLibraryApi(
        'a',
        pages: [
          LibraryApiPage(
            books: [book('a', '1'), book('a', '2'), book('a', '1')],
            hasMore: true,
          ),
        ],
      );
      final b = FakeLibraryApi(
        'b',
        pages: [
          LibraryApiPage(books: [book('b', '1')], hasMore: false),
        ],
      );

      final page = await repository([a, b]).search(query);

      expect(page.books.map((book) => book.key), ['a:1', 'b:1', 'a:2']);
      expect(page.exhaustedApis, {'b'});
      expect(page.failedApis, isEmpty);
      expect(a.calls.single.text, 'tolstoy');
    });

    test('asks only APIs that can deliver a requested format', () async {
      final archive = FakeLibraryApi(
        'a',
        formats: LibraryFormat.values.toSet(),
      );
      final papers = FakeLibraryApi('b');

      await repository([archive, papers])
          .search(const LibraryQuery(text: 'x', formats: {LibraryFormat.docx}));

      expect(archive.calls.single.formats, {LibraryFormat.docx});
      expect(papers.calls, isEmpty);
    });

    test('respects the API filter and skips exhausted APIs', () async {
      final a = FakeLibraryApi('a');
      final b = FakeLibraryApi('b');
      final repo = repository([a, b]);

      await repo.search(const LibraryQuery(text: 'x', apis: {'b'}));
      await repo.search(query, page: 1, skip: {'a'});

      expect(a.calls, isEmpty);
      expect(b.calls.map((call) => call.page), [0, 1]);
    });

    test('reports a failing API but keeps the others', () async {
      final page = await repository([
        FakeLibraryApi(
          'a',
          pages: [
            LibraryApiPage(books: [book('a', '1')], hasMore: true),
          ],
        ),
        FakeLibraryApi('b', error: const NetworkException('down')),
      ]).search(query);

      expect(page.books.map((book) => book.key), ['a:1']);
      expect(page.failedApis, {'b'});
      expect(page.exhaustedApis, {'b'});
    });

    test('throws when every API failed', () {
      expect(
        repository([FakeLibraryApi('a', error: const NetworkException('down'))])
            .search(query),
        throwsA(isA<LibrarySearchException>()),
      );
    });

    test('does not call any API for a blank query', () async {
      final a = FakeLibraryApi('a');
      final page = await repository([a]).search(const LibraryQuery(text: ' '));
      expect(page.books, isEmpty);
      expect(a.calls, isEmpty);
    });
  });

  group('download', () {
    final pdf = LibraryFile(
      name: 'scan.pdf',
      format: LibraryFormat.pdf,
      url: Uri.parse('https://example.org/scan.pdf'),
    );
    const target = LibraryBook(
      apiId: 'a',
      id: '1',
      title: 'War and Peace: Vol. 1 / "Draft"',
    );

    test('saves a verified file named after the book', () async {
      final network = FakeNetworkClient(
        files: {pdf.key: '%PDF-1.7\n'.codeUnits},
      );

      final file = await repository([
        FakeLibraryApi('a'),
      ], network: network).download(target, pdf);

      expect(file.path, '${temp.path}/War and Peace Vol. 1 Draft.pdf');
      expect(await file.readAsString(), startsWith('%PDF'));
    });

    test(
      'rejects and deletes a file that is not the promised format',
      () async {
        final network = FakeNetworkClient(
          files: {pdf.key: '<!DOCTYPE html>'.codeUnits},
        );

        await expectLater(
          repository([
            FakeLibraryApi('a'),
          ], network: network).download(target, pdf),
          throwsA(isA<LibraryInvalidFileException>()),
        );
        expect(temp.listSync(), isEmpty);
      },
    );
  });
}
