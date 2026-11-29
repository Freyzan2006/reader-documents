import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/library/application/library_providers.dart';
import 'package:reader_documents/features/library/data/models/library_book.dart';
import 'package:reader_documents/features/library/data/models/library_format.dart';
import 'package:reader_documents/features/library/data/models/library_query.dart';
import 'package:reader_documents/features/library/presentation/library_screen.dart';

import '../helpers/test_app.dart';
import 'library_fakes.dart';

void main() {
  Future<FakeLibraryRepository> pump(
    WidgetTester tester,
    FakeLibraryRepository repository,
  ) async {
    await pumpTestApp(
      tester,
      const LibraryScreen(),
      wrapApp: (app) => ProviderScope(
        overrides: [libraryRepositoryProvider.overrideWithValue(repository)],
        child: app,
      ),
    );
    await tester.pump();
    return repository;
  }

  testWidgets('shows the intro until something is searched', (tester) async {
    await pump(tester, FakeLibraryRepository());

    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Free books from Archive A · Papers B'), findsOneWidget);
    expect(find.text('Find a book'), findsOneWidget);
  });

  testWidgets('searches on submit and opens a book to download', (
    tester,
  ) async {
    final repository = await pump(
      tester,
      FakeLibraryRepository(
        pages: [
          const LibraryPage(
            books: [
              LibraryBook(
                apiId: 'a',
                id: '1',
                title: 'War and Peace',
                authors: ['Leo Tolstoy'],
                year: '1869',
                formats: {LibraryFormat.pdf, LibraryFormat.djvu},
              ),
            ],
            exhaustedApis: {'a', 'b'},
          ),
        ],
        fileList: [
          LibraryFile(
            name: 'war.pdf',
            format: LibraryFormat.pdf,
            url: Uri.parse('https://example.org/war.pdf'),
            sizeBytes: 2048,
          ),
        ],
      ),
    );

    await tester.enterText(find.byType(EditableText), 'tolstoy');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.pump();

    expect(
      repository.searches.single.query,
      const LibraryQuery(text: 'tolstoy'),
    );
    expect(find.text('War and Peace'), findsOneWidget);
    expect(find.text('Leo Tolstoy · 1869'), findsOneWidget);
    expect(find.text('Archive A'), findsWidgets);

    await tester.tap(find.text('War and Peace'));
    await tester.pumpAndSettle();

    expect(find.text('Download'), findsOneWidget);
    expect(find.text('war.pdf'), findsOneWidget);
    expect(find.text('PDF · 2.0 KB'), findsOneWidget);
  });

  testWidgets('toggling a filter re-runs the current search', (tester) async {
    final repository = await pump(tester, FakeLibraryRepository());

    await tester.enterText(find.byType(EditableText), 'tolstoy');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(find.text('Nothing found'), findsOneWidget);

    await tester.tap(find.text('DjVu'));
    await tester.pump();

    expect(
      repository.searches.last.query,
      const LibraryQuery(text: 'tolstoy', formats: {LibraryFormat.djvu}),
    );
  });
}
