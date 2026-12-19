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
  Future<void> animateSheet(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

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

  testWidgets('applies several filter changes with one search', (tester) async {
    final repository = await pump(tester, FakeLibraryRepository());

    await tester.enterText(find.byType(EditableText), 'tolstoy');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(find.text('Nothing found'), findsOneWidget);

    await tester.tap(find.text('Filters'));
    await animateSheet(tester);
    await tester.tap(find.text('PDF').first);
    await tester.tap(find.text('DOCX'));
    expect(repository.searches, hasLength(1));
    await tester.tap(find.text('Show results'));
    await animateSheet(tester);
    await tester.pump();

    expect(
      repository.searches.last.query,
      const LibraryQuery(text: 'tolstoy', formats: {LibraryFormat.djvu}),
    );
    expect(repository.searches, hasLength(2));
  });

  testWidgets('searches after typing and hides results for the old query', (
    tester,
  ) async {
    final pages = <LibraryPage>[
      const LibraryPage(
        books: [
          LibraryBook(
            apiId: 'a',
            id: 'chekhov',
            title: 'Чехов: рассказы',
            authors: ['Антон Чехов'],
          ),
        ],
        exhaustedApis: {'a', 'b'},
      ),
    ];
    final repository = await pump(tester, FakeLibraryRepository(pages: pages));

    await tester.enterText(find.byType(EditableText), 'Чехов');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.text('Чехов: рассказы'), findsOneWidget);
    expect(repository.searches.single.query.text, 'Чехов');

    pages.clear();
    await tester.enterText(find.byType(EditableText), 'Лем');
    await tester.pump();
    expect(find.text('Чехов: рассказы'), findsNothing);
    expect(repository.searches.length, 1);

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(repository.searches.last.query.text, 'Лем');
    expect(find.text('Nothing found'), findsOneWidget);

    await tester.tap(find.text('Filters'));
    await animateSheet(tester);
    await tester.tap(find.text('Author'));
    await tester.tap(find.text('Show results'));
    await animateSheet(tester);
    await tester.pump();
    expect(
      repository.searches.last.query,
      const LibraryQuery(text: 'Лем', field: LibrarySearchField.author),
    );
    expect(find.text('Nothing found'), findsOneWidget);
  });

  testWidgets('rapid typing sends only the final query', (tester) async {
    final repository = await pump(tester, FakeLibraryRepository());
    final input = find.byType(EditableText);

    await tester.enterText(input, 'Л');
    await tester.pump(const Duration(milliseconds: 250));
    await tester.enterText(input, 'Ле');
    await tester.pump(const Duration(milliseconds: 250));
    await tester.enterText(input, 'Лем');
    await tester.pump(const Duration(milliseconds: 599));
    expect(repository.searches, isEmpty);

    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    expect(repository.searches, hasLength(1));
    expect(repository.searches.single.query.text, 'Лем');
  });

  testWidgets('changing search field cancels the pending text request', (
    tester,
  ) async {
    final repository = await pump(tester, FakeLibraryRepository());
    await tester.enterText(find.byType(EditableText), 'Лем');
    await tester.tap(find.text('Filters'));
    await animateSheet(tester);
    expect(repository.searches, isEmpty);
    await tester.tap(find.text('Author'));
    expect(repository.searches, isEmpty);
    await tester.tap(find.text('Show results'));
    await animateSheet(tester);
    await tester.pump();

    expect(repository.searches, hasLength(1));
    expect(
      repository.searches.single.query,
      const LibraryQuery(text: 'Лем', field: LibrarySearchField.author),
    );

    await tester.pump(const Duration(milliseconds: 600));
    expect(repository.searches, hasLength(1));
  });

  testWidgets('dismiss discards draft filters and reset restores defaults', (
    tester,
  ) async {
    final repository = await pump(tester, FakeLibraryRepository());
    await tester.enterText(find.byType(EditableText), 'Лем');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();

    await tester.tap(find.text('Filters'));
    await animateSheet(tester);
    await tester.tap(find.text('Author'));
    Navigator.of(tester.element(find.text('Author'))).pop();
    await animateSheet(tester);
    expect(repository.searches, hasLength(1));
    expect(repository.searches.last.query.field, LibrarySearchField.all);

    await tester.tap(find.text('Filters'));
    await animateSheet(tester);
    await tester.tap(find.text('Author'));
    await tester.tap(find.text('Show results'));
    await animateSheet(tester);
    expect(repository.searches, hasLength(2));
    expect(repository.searches.last.query.field, LibrarySearchField.author);

    await tester.tap(find.text('Filters'));
    await animateSheet(tester);
    await tester.tap(find.text('Reset'));
    await tester.tap(find.text('Show results'));
    await animateSheet(tester);
    expect(repository.searches, hasLength(3));
    expect(repository.searches.last.query, const LibraryQuery(text: 'Лем'));
  });

  testWidgets('does not claim nothing was found when a source failed', (
    tester,
  ) async {
    await pump(
      tester,
      FakeLibraryRepository(
        pages: const [
          LibraryPage(books: [], exhaustedApis: {'a', 'b'}, failedApis: {'b'}),
        ],
      ),
    );

    await tester.enterText(find.byType(EditableText), 'Лем');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.pump();

    expect(find.text('Nothing found'), findsNothing);
    expect(find.textContaining('Papers B did not respond'), findsOneWidget);
  });
}
