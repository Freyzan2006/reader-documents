import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/application/continue_reading_tile.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/settings/application/settings_providers.dart';
import 'package:reader_documents/features/settings/presentation/settings_screen.dart';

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

  testWidgets('settings shows a tile hint instead of a permanent section', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call);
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
          settingsProvider.overrideWith(TestSettingsNotifier.new),
          continueReadingTileHintSeenProvider.overrideWith(() => _Hint(false)),
        ],
        child: const SettingsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Add a Quick Settings tile'), findsOneWidget);
    expect(find.text('Quick Settings'), findsNothing);
    expect(find.text('Continue reading tile'), findsNothing);
    expect(find.text('Add tile'), findsOneWidget);

    await tester.tap(find.text('Add tile'));
    await tester.pumpAndSettle();

    expect(calls.where((call) => call.method == 'requestAdd'), hasLength(1));
    expect(find.textContaining('Add a Quick Settings tile'), findsNothing);
  });

  testWidgets('settings hides the tile hint once seen', (tester) async {
    await pumpTestApp(
      tester,
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(TestSettingsNotifier.new),
          continueReadingTileHintSeenProvider.overrideWith(() => _Hint(true)),
        ],
        child: const SettingsScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add tile'), findsNothing);
    expect(find.textContaining('Add a Quick Settings tile'), findsNothing);
  });
}
