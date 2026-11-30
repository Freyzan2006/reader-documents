import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/presentation/viewer/common/document_viewer_search_bar.dart';
import 'package:reader_documents/features/documents/presentation/viewer/contract/document_viewer_controller.dart';

import '../helpers/test_app.dart';

final class _Session extends DocumentSearchSession {
  _Session({this.hasNoText = false});

  @override
  final bool hasNoText;
  @override
  bool get isPreparing => false;
  @override
  bool get hasMatches => false;
  @override
  int? get currentIndex => null;
  @override
  int get matchCount => 0;
  @override
  Future<void> prepare() async {}
  @override
  void startTextSearch(String text) {}
  @override
  void resetTextSearch() {}
  @override
  void goToNextMatch() {}
  @override
  void goToPrevMatch() {}
}

Widget _bar(DocumentSearchSession session) => DocumentViewerSearchBar(
  controller: TextEditingController(),
  session: session,
  onClose: () {},
);

void main() {
  testWidgets('explains that a scan without text cannot be searched', (
    tester,
  ) async {
    await pumpTestApp(tester, _bar(_Session(hasNoText: true)));

    expect(find.textContaining('no text layer'), findsOneWidget);
    expect(find.byType(AppInput), findsNothing);
  });

  testWidgets('offers the search field when the document has text', (
    tester,
  ) async {
    await pumpTestApp(tester, _bar(_Session()));

    expect(find.byType(AppInput), findsOneWidget);
    expect(find.textContaining('no text layer'), findsNothing);
  });
}
