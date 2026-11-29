import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/application/document_shortcuts.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/presentation/actions/recent_document_shortcuts.dart';

final class _Documents extends DocumentsNotifier {
  _Documents(this.files);

  final List<DocumentFile> files;

  @override
  Future<List<DocumentFile>> build() async => files;
}

final class _RecentlyOpened extends RecentlyOpenedNotifier {
  _RecentlyOpened(this.dates);

  final Map<String, DateTime> dates;

  @override
  Future<Map<String, DateTime>> build() async => dates;
}

final class _Titles extends DocumentTitlesNotifier {
  _Titles(this.titles);

  final Map<String, String> titles;

  @override
  Future<Map<String, String>> build() async => titles;
}

void main() {
  const channel = MethodChannel('plugins.flutter.io/quick_actions');
  late bool previousSupported;

  setUp(() {
    previousSupported = DocumentShortcuts.supported;
    DocumentShortcuts.supported = true;
    DocumentShortcuts.takePending();
  });

  tearDown(() {
    DocumentShortcuts.supported = previousSupported;
    DocumentShortcuts.takePending();
  });

  test('shortcut type maps back to document path', () {
    const path = '/documents/report.pdf';
    final type = DocumentShortcuts.typeFor(path);

    expect(DocumentShortcuts.pathFromType(type), path);
    expect(DocumentShortcuts.pathFromType('other:$path'), isNull);
    expect(DocumentShortcuts.pathFromType(DocumentShortcuts.prefix), isNull);
  });

  test('launched shortcut is emitted and kept until taken', () {
    final opened = <String>[];
    final subscription = DocumentShortcuts.opened.listen(opened.add);
    addTearDown(subscription.cancel);

    DocumentShortcuts.handleType('document:/documents/report.pdf');

    expect(opened, ['/documents/report.pdf']);
    expect(DocumentShortcuts.takePending(), '/documents/report.pdf');
    expect(DocumentShortcuts.takePending(), isNull);

    DocumentShortcuts.handleType('unknown');
    expect(opened, hasLength(1));
  });

  testWidgets('publishes four recent documents as shortcuts', (tester) async {
    final calls = <List<Map<String, String?>>>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      if (call.method == 'setShortcutItems') {
        calls.add([
          for (final item in call.arguments as List)
            Map<String, String?>.from(item as Map),
        ]);
      }
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );

    final files = [
      for (var i = 0; i < 5; i++)
        DocumentFile(
          path: '/documents/file$i.pdf',
          name: 'file$i.pdf',
          type: DocumentType.pdf,
          sizeBytes: 0,
          modifiedAt: DateTime(2025, 1, i + 1),
        ),
    ];
    final dates = {
      for (var i = 0; i < files.length; i++)
        files[i].path: DateTime(2025, 1, files.length - i),
    };

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          documentsProvider.overrideWith(() => _Documents(files)),
          recentlyOpenedProvider.overrideWith(() => _RecentlyOpened(dates)),
          documentTitlesProvider.overrideWith(
            () => _Titles({files.first.path: 'Отчёт'}),
          ),
        ],
        child: const RecentDocumentShortcuts(),
      ),
    );
    await tester.pumpAndSettle();

    expect(calls, isNotEmpty);
    final items = calls.last;
    expect(items, hasLength(DocumentShortcuts.maxCount));
    expect(
      items.map((item) => item['type']).toList(),
      files
          .take(4)
          .map((file) => DocumentShortcuts.typeFor(file.path))
          .toList(),
    );
    expect(items.first['localizedTitle'], 'Отчёт');
    expect(items.last['localizedTitle'], 'file3.pdf');
  });
}
