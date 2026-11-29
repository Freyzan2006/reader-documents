import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/library/presentation/library_book_tile.dart';
import 'package:reader_documents/features/settings/application/settings_providers.dart';
import 'package:reader_documents/features/settings/data/app_settings.dart';

import '../helpers/test_app.dart';

class _Settings extends SettingsNotifier {
  _Settings(this.previews);

  final DocumentPreviews previews;

  @override
  Future<AppSettings> build() async =>
      AppSettings.defaults.copyWith(documentPreviews: previews);
}

void main() {
  final cover = Uri.parse('https://archive.org/services/img/book');

  Future<void> pump(
    WidgetTester tester,
    DocumentPreviews previews,
    GraphicsMode graphics,
  ) async {
    await pumpTestApp(
      tester,
      Center(child: LibraryCover(url: cover)),
      graphics: graphics,
      wrapApp: (app) => ProviderScope(
        overrides: [settingsProvider.overrideWith(() => _Settings(previews))],
        child: app,
      ),
    );
    await tester.pump();
  }

  final cases = {
    (DocumentPreviews.auto, GraphicsMode.quality): true,
    (DocumentPreviews.auto, GraphicsMode.performance): false,
    (DocumentPreviews.show, GraphicsMode.performance): true,
    (DocumentPreviews.hide, GraphicsMode.quality): false,
  };

  for (final MapEntry(key: (previews, graphics), value: loads)
      in cases.entries) {
    testWidgets('previews ${previews.name} + ${graphics.name} '
        '${loads ? 'loads' : 'skips'} the cover', (tester) async {
      await pump(tester, previews, graphics);

      expect(find.byType(Image), loads ? findsOneWidget : findsNothing);
      if (!loads) expect(find.byIcon(AppIcons.bookOpen), findsOneWidget);
    });
  }
}
