import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:reader_documents/features/documents/application/continue_reading_tile.dart';
import 'package:reader_documents/features/settings/presentation/continue_reading_tile_section.dart';

import '../helpers/test_app.dart';

void main() {
  const channel = MethodChannel(
    'uz.freyzan.mdocumentsmanager/continue_reading_tile',
  );
  late bool previousSupported;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    previousSupported = ContinueReadingTile.supported;
    ContinueReadingTile.supported = true;
  });

  tearDown(() {
    ContinueReadingTile.supported = previousSupported;
  });

  testWidgets('adds the tile through the system dialog', (tester) async {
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
      const ProviderScope(child: ContinueReadingTileSection()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Continue reading tile'), findsOneWidget);
    expect(find.text('Add tile'), findsOneWidget);

    await tester.tap(find.text('Add tile'));
    await tester.pumpAndSettle();

    expect(calls.where((call) => call.method == 'requestAdd'), hasLength(1));
    expect(find.text('Tile added'), findsOneWidget);
  });

  testWidgets('button is hidden on unsupported platforms', (tester) async {
    ContinueReadingTile.supported = false;

    await pumpTestApp(
      tester,
      const ProviderScope(child: ContinueReadingTileSection()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add tile'), findsNothing);
  });
}
