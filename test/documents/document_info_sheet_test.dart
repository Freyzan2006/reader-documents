import 'package:flutter/material.dart' show Material;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/presentation/viewer/common/document_viewer_header_overlay.dart';
import 'package:reader_documents/features/documents/presentation/viewer/common/document_viewer_toolbar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

Future<void> _pumpToolbar(WidgetTester tester, String name) async {
  SharedPreferences.setMockInitialValues({});
  final file = DocumentFile(
    path: '/storage/Download/Reports/$name',
    name: name,
    type: DocumentType.pdf,
    sizeBytes: 4823041,
    modifiedAt: DateTime(2026, 11, 3),
  );
  await pumpTestApp(
    tester,
    Material(
      child: Stack(
        children: [
          DocumentViewerHeaderOverlay(
            visible: true,
            child: DocumentViewerToolbar(
              file: file,
              title: name,
              viewerController: null,
              onSearch: () {},
              onScreenshot: () {},
              onShowPages: () {},
              isBookmarked: false,
              onToggleBookmark: () {},
              onMenuOpenChanged: (_) {},
            ),
          ),
        ],
      ),
    ),
    wrapApp: (app) => ProviderScope(child: app),
  );
}

void main() {
  testWidgets('tapping the title island shows the full file name', (
    tester,
  ) async {
    const name =
        'Annual company report 2026 — final version for the board of directors.pdf';
    await _pumpToolbar(tester, name);

    await tester.tap(find.text(name));
    await tester.pumpAndSettle();

    final fullTitle = find.byKey(const ValueKey('documentInfoTitle'));
    expect(fullTitle, findsOneWidget);
    expect(tester.widget<Text>(fullTitle).maxLines, isNull);
    expect(find.text('/storage/Download/Reports'), findsOneWidget);
  });

  testWidgets('the menu groups quick actions and links to the file info', (
    tester,
  ) async {
    await _pumpToolbar(tester, 'report.pdf');

    await tester.tap(find.bySemanticsLabel('Document actions'));
    await tester.pumpAndSettle();
    expect(find.text('Favorite'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('PDF · 4.6 MB'), findsOneWidget);

    await tester.tap(find.text('About file'));
    await tester.pumpAndSettle();
    expect(find.text('Favorite'), findsNothing);
    expect(find.byKey(const ValueKey('documentInfoTitle')), findsOneWidget);
  });
}
