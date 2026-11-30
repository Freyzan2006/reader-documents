import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/document_shortcuts.dart';
import 'package:reader_documents/features/documents/application/providers/recent_shortcuts_hint.dart';
import 'package:reader_documents/features/settings/presentation/recent_shortcuts_hint.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

void main() {
  late bool previousSupported;

  setUp(() {
    previousSupported = DocumentShortcuts.supported;
    DocumentShortcuts.supported = true;
  });

  tearDown(() => DocumentShortcuts.supported = previousSupported);

  testWidgets('shortcuts hint shows and dismisses', (tester) async {
    final hint = FakeRecentShortcutsHintRepository(false);

    await pumpTestApp(
      tester,
      ProviderScope(
        overrides: [
          recentShortcutsHintRepositoryProvider.overrideWithValue(hint),
        ],
        child: const RecentShortcutsHint(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Long press the app icon to open your recent documents'),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(AppIcons.x));
    await tester.pumpAndSettle();

    expect(hint.seen, isTrue);
    expect(
      find.text('Long press the app icon to open your recent documents'),
      findsNothing,
    );
  });

  testWidgets('shortcuts hint stays hidden once seen', (tester) async {
    await pumpTestApp(
      tester,
      ProviderScope(
        overrides: [
          recentShortcutsHintRepositoryProvider.overrideWithValue(
            FakeRecentShortcutsHintRepository(true),
          ),
        ],
        child: const RecentShortcutsHint(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppCard), findsNothing);
  });

  testWidgets('shortcuts hint hidden when shortcuts unsupported', (
    tester,
  ) async {
    DocumentShortcuts.supported = false;
    await pumpTestApp(
      tester,
      ProviderScope(
        overrides: [
          recentShortcutsHintRepositoryProvider.overrideWithValue(
            FakeRecentShortcutsHintRepository(false),
          ),
        ],
        child: const RecentShortcutsHint(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppCard), findsNothing);
  });
}
