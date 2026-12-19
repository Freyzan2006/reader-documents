import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/models/document_origin.dart';
import 'package:reader_documents/features/documents/data/models/document_removal.dart';
import 'package:reader_documents/features/documents/data/repositories/document_origins_repository.dart';
import 'package:reader_documents/features/documents/presentation/actions/document_commands.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

class _Origins extends DocumentOriginsRepository {
  const _Origins(this.origins);

  final Map<String, DocumentOrigin> origins;

  @override
  Future<DocumentOrigin?> load(String documentPath) async =>
      origins[documentPath];
}

class _Probe {
  DocumentRemoval? removal;
  bool answered = false;
}

Future<_Probe> _ask(
  WidgetTester tester,
  DocumentFile file,
  DocumentOrigin origin,
) async {
  final probe = _Probe();
  await pumpTestApp(
    tester,
    Builder(
      builder: (context) => Center(
        child: GestureDetector(
          onTap: () async {
            probe.removal = await DocumentCommands.confirmDelete(context, file);
            probe.answered = true;
          },
          child: const Text('Ask'),
        ),
      ),
    ),
    wrapApp: (app) => ProviderScope(
      overrides: [
        documentOriginsRepositoryProvider.overrideWithValue(
          _Origins({file.path: origin}),
        ),
      ],
      child: app,
    ),
  );
  await tester.tap(find.text('Ask'));
  await tester.pumpAndSettle();
  return probe;
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  final file = testDocuments.first;

  testWidgets('a file kept only in the app is deleted for good', (
    tester,
  ) async {
    final probe = await _ask(tester, file, const DocumentOrigin.app());

    expect(find.text('Delete document?'), findsOneWidget);
    expect(find.textContaining('stored only in this app'), findsOneWidget);
    await _tap(tester, 'Delete');

    expect(probe.removal?.paths, [file.path]);
    expect(probe.removal?.deleteOriginals, isFalse);
  });

  testWidgets('an imported file says the original stays on the device', (
    tester,
  ) async {
    final probe = await _ask(tester, file, const DocumentOrigin.device());

    expect(find.text('Remove from app?'), findsOneWidget);
    expect(
      find.textContaining('original file on your device stays'),
      findsOneWidget,
    );
    expect(
      find.text('Also delete the original from this device'),
      findsNothing,
    );
    await _tap(tester, 'Cancel');

    expect(probe.answered, isTrue);
    expect(probe.removal, isNull);
  });

  testWidgets('the original can be deleted too when the device allows it', (
    tester,
  ) async {
    final probe = await _ask(
      tester,
      file,
      const DocumentOrigin.device(originalUri: 'content://a'),
    );

    expect(find.text('Remove'), findsOneWidget);
    await _tap(tester, 'Also delete the original from this device');
    expect(
      find.textContaining('deleted from this app and from your device'),
      findsOneWidget,
    );
    await _tap(tester, 'Delete');

    expect(probe.removal?.deleteOriginals, isTrue);
  });
}
