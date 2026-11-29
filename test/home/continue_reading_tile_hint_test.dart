import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/application/continue_reading_tile.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/home/presentation/continue_reading/home_quick_tile_hint.dart';

import '../helpers/test_app.dart';

class _Hint extends ContinueReadingTileHintNotifier {
  _Hint(this._seen);

  bool _seen;

  @override
  Future<bool> build() async => _seen;

  @override
  Future<void> markSeen() async {
    _seen = true;
    state = const AsyncData(true);
  }
}

void main() {
  const channel = MethodChannel(
    'uz.freyzan.mdocumentsmanager/continue_reading_tile',
  );
  late bool previousSupported;

  setUp(() {
    previousSupported = ContinueReadingTile.supported;
    ContinueReadingTile.supported = true;
  });

  tearDown(() {
    ContinueReadingTile.supported = previousSupported;
  });

  testWidgets('home hint adds the tile and then hides itself', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      return switch (call.method) {
        'canRequest' => true,
        'requestAdd' => 'added',
        _ => null,
      };
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );

    await pumpTestApp(
      tester,
      ProviderScope(
        overrides: [
          continueReadingTileHintSeenProvider.overrideWith(() => _Hint(false)),
        ],
        child: const HomeQuickTileHint(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Add a Quick Settings tile'), findsOneWidget);
    expect(find.text('Add tile'), findsOneWidget);

    await tester.tap(find.text('Add tile'));
    await tester.pumpAndSettle();

    expect(find.text('Tile added'), findsOneWidget);
    expect(find.textContaining('Add a Quick Settings tile'), findsNothing);
  });

  testWidgets('home hint stays hidden once seen', (tester) async {
    await pumpTestApp(
      tester,
      ProviderScope(
        overrides: [
          continueReadingTileHintSeenProvider.overrideWith(() => _Hint(true)),
        ],
        child: const HomeQuickTileHint(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add tile'), findsNothing);
  });
}
