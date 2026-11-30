import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/continue_reading_tile.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/presentation/actions/continue_reading_tile_hint.dart';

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

  testWidgets('hint adds the tile and then hides itself', (tester) async {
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
        child: const ContinueReadingTileHint(),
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

  testWidgets('hint explains manual add and can be dismissed', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'canRequest' ? false : null,
    );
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
        child: const ContinueReadingTileHint(),
      ),
    );
    await tester.pumpAndSettle();

    const instruction =
        'Open Quick Settings, tap Edit, then add the «Continue reading» tile';
    expect(find.text(instruction), findsOneWidget);
    expect(find.text('Add tile'), findsNothing);

    await tester.tap(find.byIcon(AppIcons.x));
    await tester.pumpAndSettle();

    expect(find.text(instruction), findsNothing);
  });

  testWidgets('hint stays hidden once seen', (tester) async {
    await pumpTestApp(
      tester,
      ProviderScope(
        overrides: [
          continueReadingTileHintSeenProvider.overrideWith(() => _Hint(true)),
        ],
        child: const ContinueReadingTileHint(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add tile'), findsNothing);
  });
}
