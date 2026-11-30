import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/djvu/djvu_document.dart';
import 'package:reader_documents/features/documents/data/djvu/djvu_worker.dart';

const _fixture = 'test/fixtures/djvu/sample.djvu';

void main() {
  group('DjvuDocument (native decoder)', () {
    late DjvuWorker worker;

    setUp(() async => worker = await DjvuWorker.spawn());
    tearDown(() => worker.dispose());

    test('reads page sizes and the outline without decoding pages', () async {
      final document = await DjvuDocument.open(worker, _fixture);

      expect(document.pageSizes, [(200, 300), (300, 200), (200, 300)]);
      expect(document.outline.map((node) => node.title), [
        'Part one',
        'Part two',
        'Elsewhere',
      ]);
      expect(document.outline.map((node) => node.pageNumber), [1, 3, null]);
      expect(document.outline.first.children.single.pageNumber, 2);
      document.close();
    });

    test('renders a page scaled to the requested width', () async {
      final document = await DjvuDocument.open(worker, _fixture);

      final raster = await document.renderPage(1, 150).result;

      expect(raster, isNotNull);
      expect((raster!.width, raster.height), (150, 100));
      expect(raster.rgba.length, 150 * 100 * 4);
      // The landscape page is solid green.
      final centre = (50 * 150 + 75) * 4;
      expect(raster.rgba[centre + 1], greaterThan(raster.rgba[centre]));
      expect(raster.rgba[centre + 1], greaterThan(raster.rgba[centre + 2]));
      document.close();
    });

    test('tiles reproduce the page render, clipped at its edges', () async {
      final document = await DjvuDocument.open(worker, _fixture);
      final page = (await document.renderPage(0, 150).result)!;
      expect((page.width, page.height), (150, 225));

      final tile = (await document.renderTile(0, 150, (
        size: 64,
        col: 2,
        row: 3,
      )).result)!;
      expect((tile.width, tile.height), (150 - 128, 225 - 192));
      for (final (x, y) in [(0, 0), (21, 32), (10, 20)]) {
        final inTile = (y * tile.width + x) * 4;
        final inPage = ((192 + y) * page.width + 128 + x) * 4;
        expect(
          tile.rgba.sublist(inTile, inTile + 4),
          page.rgba.sublist(inPage, inPage + 4),
        );
      }

      await expectLater(
        document.renderTile(0, 150, (size: 64, col: 3, row: 0)).result,
        throwsA(isA<RemoteError>()),
      );
      document.close();
    });

    test('fails the render of a page outside the document', () async {
      final document = await DjvuDocument.open(worker, _fixture);
      await expectLater(
        document.renderPage(7, 100).result,
        throwsA(
          isA<RemoteError>().having(
            (e) => '$e',
            'toString',
            contains('page 8'),
          ),
        ),
      );
      document.close();
    });

    test('cancelling a render settles it without failing', () async {
      final document = await DjvuDocument.open(worker, _fixture);
      final jobs = [for (var i = 0; i < 3; i++) document.renderPage(i, 400)];
      jobs.first.cancel();

      // A render the worker already started still finishes, so the
      // cancelled one is null or a page; queue order and dropping are
      // covered deterministically by IsolateWorker's tests.
      final results = await Future.wait(jobs.map((job) => job.result));
      expect(results.first, anyOf(isNull, isA<DjvuRaster>()));
      expect(results.skip(1), everyElement(isA<DjvuRaster>()));
      document.close();
    });

    test('closing a document settles its renders and stops new ones', () async {
      final document = await DjvuDocument.open(worker, _fixture);
      final jobs = [for (var i = 0; i < 3; i++) document.renderPage(i, 400)];
      document.close();

      // A render already running when the close arrives may still finish;
      // the rest are dropped, and none is left hanging.
      final results = await Future.wait(jobs.map((job) => job.result));
      expect(results.whereType<DjvuRaster>().length, lessThan(3));
      expect(await document.renderPage(0, 100).result, isNull);
    });

    test(
      'reads page text with word boxes flipped to a bottom-left origin',
      () async {
        final document = await DjvuDocument.open(worker, _fixture);

        final first = await document.pageText(1);
        expect(first.pageNumber, 1);
        expect(first.text, 'Hello DjVu world\nПривет мир');
        final hello = first.words.first.rect;
        expect(
          (hello.left, hello.top, hello.right, hello.bottom),
          (10, 290, 60, 270),
        );
        expect(first.words.last.line, 1);

        expect((await document.pageText(2)).text, isEmpty);
        expect((await document.pageText(3)).text, 'hello again');
        document.close();
      },
    );

    test('rejects a file that is not DjVu', () {
      expect(
        DjvuDocument.open(worker, 'test/fixtures/docx/lists.docx'),
        throwsA(isA<DjvuOpenException>()),
      );
    });
  });

  test('page sizes fall back to a readable neighbour', () {
    expect(normalizePageSizes([(0, 0), (10, 20), (0, 0), (30, 40)]), [
      (10, 20),
      (10, 20),
      (10, 20),
      (30, 40),
    ]);
  });

  test('a malformed outline is treated as empty', () {
    expect(parseDjvuOutline('not json'), isEmpty);
  });
}
