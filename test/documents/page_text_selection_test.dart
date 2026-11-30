import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/models/document_page_text.dart';
import 'package:reader_documents/features/documents/data/models/document_rect.dart';
import 'package:reader_documents/features/documents/presentation/viewer/common/page_text_selection.dart';

(String, DocumentRect) _word(String text, double left) =>
    (text, DocumentRect(left, 20, left + 40, 10));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // "alpha beta gamma": alpha 0..5, beta 6..10, gamma 11..16.
  final page = DocumentPageText.fromLines(3, [
    [_word('alpha', 0), _word('beta', 50), _word('gamma', 100)],
  ]);
  late PageTextSelectionController controller;

  setUp(() => controller = PageTextSelectionController());

  (int, int)? range() => controller.value == null
      ? null
      : (controller.value!.start, controller.value!.end);

  test('a long press selects the word and dragging grows it', () {
    controller.selectWord(page, page.words[1]);
    expect(controller.value!.text, 'beta');

    controller.extendTo(14);
    expect(range(), (6, 14));
    controller.extendTo(2);
    expect(range(), (2, 10));
  });

  test('dragging an edge past the other one swaps the edges', () {
    controller.selectWord(page, page.words[1]);

    expect(controller.moveEdge(SelectionEdge.end, 13), SelectionEdge.end);
    expect(range(), (6, 13));
    expect(controller.moveEdge(SelectionEdge.start, 15), SelectionEdge.end);
    expect(range(), (13, 15));
    // Reaching the other edge keeps the selection non-empty.
    expect(controller.moveEdge(SelectionEdge.end, 13), SelectionEdge.end);
    expect(range(), (13, 15));
  });

  test('select all covers the page and is reported as such', () {
    controller.selectWord(page, page.words[0]);
    expect(controller.value!.isSelectingAllText, isFalse);

    controller.value!.selectAllText();
    expect(range(), (0, 16));
    expect(controller.value!.isSelectingAllText, isTrue);
  });

  test('offers a highlight draft for the page', () {
    controller
      ..selectWord(page, page.words[0])
      ..extendTo(10);
    final draft = controller.value!.highlightDraft;

    expect(
      (draft.pageNumber, draft.startIndex, draft.endIndex, draft.text),
      (3, 0, 10, 'alpha beta'),
    );
    expect(draft.rects.single.right, 90);
  });

  test('copies the selected text', () async {
    String? copied;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        });
    controller.selectWord(page, page.words[2]);

    controller.value!.copyTextSelection();
    await Future<void>.delayed(Duration.zero);
    expect(copied, 'gamma');
  });

  test('clear drops the selection and notifies once', () {
    var notified = 0;
    controller
      ..selectWord(page, page.words[0])
      ..addListener(() => notified++)
      ..clear()
      ..clear();

    expect(controller.value, isNull);
    expect(notified, 1);
  });
}
