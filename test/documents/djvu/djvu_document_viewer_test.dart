import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/djvu/djvu_workers.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/models/document_highlight.dart';
import 'package:reader_documents/features/documents/presentation/viewer/contract/document_viewer_controller.dart';
import 'package:reader_documents/features/documents/presentation/viewer/djvu/djvu_document_viewer.dart';
import 'package:reader_documents/features/documents/presentation/viewer/djvu/djvu_page_image.dart';

import '../../helpers/test_app.dart';

const _fixture = 'test/fixtures/djvu/sample.djvu';

DjvuDocumentViewer _viewer({
  required String path,
  required ValueChanged<DocumentViewerController> onReady,
  required List<int?> pages,
  int initialPage = 1,
  Key? key,
}) => DjvuDocumentViewer(
  key: key,
  file: DocumentFile(
    path: path,
    name: 'sample.djvu',
    type: DocumentType.djvu,
    sizeBytes: 0,
    modifiedAt: DateTime(2026),
  ),
  initialPageNumber: initialPage,
  highlights: ValueNotifier(const <DocumentHighlight>[]),
  onPageChanged: pages.add,
  onReady: onReady,
  onBackgroundTap: () => true,
  passwordProvider: () async => null,
  buildContextMenu: (_, _, _) => null,
  buildMagnifier: (_, content, _) => content,
  buildErrorBanner: (_, {required isPasswordProtected, required onBack}) =>
      const Text('error'),
  buildLoadingBanner: (_) => const Text('loading'),
);

/// Lets the decoder isolate answer, then lays out what it sent back.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
}

void main() {
  // Each test needs its own decoder isolate: replies are delivered in the
  // zone that spawned it, and every test runs in a fresh fake-async zone.
  tearDown(DjvuWorkers.reset);

  testWidgets('opens on the saved page and reports it ready', (tester) async {
    tester.view
      ..physicalSize = const Size(400, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    DocumentViewerController? controller;
    final pages = <int?>[];

    await pumpTestApp(
      tester,
      _viewer(
        path: _fixture,
        initialPage: 3,
        pages: pages,
        onReady: (ready) => controller = ready,
      ),
    );
    await _settle(tester);

    expect(controller, isNotNull);
    expect(controller!.pageCount, 3);
    expect(controller!.currentPage, 3);
    expect(pages.last, 3);
    expect(controller!.outline, hasLength(3));
    expect(find.byType(DjvuPageImage), findsWidgets);
  });

  testWidgets('navigates and zooms through the controller', (tester) async {
    tester.view
      ..physicalSize = const Size(400, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    DocumentViewerController? controller;
    final pages = <int?>[];

    await pumpTestApp(
      tester,
      _viewer(path: _fixture, pages: pages, onReady: (c) => controller = c),
    );
    await _settle(tester);
    expect(controller!.currentPage, 1);

    await controller!.goToPage(2);
    await tester.pump();
    expect(controller!.currentPage, 2);

    await controller!.zoomIn();
    await tester.pump();
    expect(controller!.zoom, greaterThan(1));
    expect(controller!.currentPage, 2);

    await controller!.setZoom(100);
    expect(controller!.zoom, controller!.maxZoom);
    await controller!.setZoom(0);
    expect(controller!.zoom, controller!.minZoom);
  });

  testWidgets('searches the text layer and scrolls to each match', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(400, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    DocumentViewerController? controller;

    await pumpTestApp(
      tester,
      _viewer(path: _fixture, pages: [], onReady: (c) => controller = c),
    );
    await _settle(tester);
    final search = controller!.search!;

    await tester.runAsync(search.prepare);
    search.startTextSearch('hello');
    await tester.pump();

    expect(search.matchCount, 2);
    expect(search.currentIndex, 0);
    final highlights = find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint &&
          '${widget.painter.runtimeType}' == '_HighlightPainter',
    );
    // Both pages with a match (1 and 3) are within the built range.
    expect(highlights, findsNWidgets(2));

    search.goToNextMatch();
    await tester.pump();
    expect(search.currentIndex, 1);
    expect(controller!.currentPage, 3);
  });

  testWidgets('draws sharp tiles over the page when zoomed in', (tester) async {
    // A narrow window, so the 200 px wide scan has more detail than the
    // page shows at zoom 1.
    tester.view
      ..physicalSize = const Size(100, 150)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    DocumentViewerController? controller;

    await pumpTestApp(
      tester,
      _viewer(path: _fixture, pages: [], onReady: (c) => controller = c),
    );
    await _settle(tester);
    final tiles = find.byWidgetPredicate(
      (widget) => widget is DjvuPageImage && widget.tile != null,
    );
    expect(tiles, findsNothing);

    await controller!.setZoom(3);
    await _settle(tester);
    expect(tiles, findsWidgets);
    expect(
      tester.widgetList<DjvuPageImage>(tiles).map((t) => t.renderWidth).toSet(),
      {200},
    );

    await controller!.setZoom(1);
    await _settle(tester);
    expect(tiles, findsNothing);
  });

  testWidgets('shows the error banner for a file it cannot read', (
    tester,
  ) async {
    final missing =
        '${Directory.systemTemp.path}/missing-${DateTime.now().microsecondsSinceEpoch}.djvu';
    await pumpTestApp(
      tester,
      _viewer(path: missing, pages: [], onReady: (_) {}),
    );
    await _settle(tester);
    expect(find.text('error'), findsOneWidget);
  });
}
