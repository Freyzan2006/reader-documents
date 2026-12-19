import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/presentation/favorites/favorites_screen.dart';
import 'package:reader_documents/features/settings/application/settings_providers.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

class _Documents extends DocumentsNotifier {
  @override
  Future<List<DocumentFile>> build() async => testDocuments;
}

void main() {
  testWidgets('empty favorites lets you pick documents right there', (
    tester,
  ) async {
    final favorites = FakeFavoritesRepository();
    await pumpTestApp(
      tester,
      const FavoritesScreen(),
      wrapApp: (app) => ProviderScope(
        overrides: [
          settingsProvider.overrideWith(TestSettingsNotifier.new),
          documentsProvider.overrideWith(_Documents.new),
          favoritesRepositoryProvider.overrideWithValue(favorites),
        ],
        child: app,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Choose documents'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(testDocuments.first.name));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to favorites'));
    await tester.pumpAndSettle();

    expect(favorites.values.keys, [testDocuments.first.path]);
    expect(find.text('Choose documents'), findsNothing);
    expect(find.text('Added 1 to favorites'), findsOneWidget);
  });
}
