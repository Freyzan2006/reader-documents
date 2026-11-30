import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:reader_documents/features/documents/data/models/document_highlight.dart';
import 'package:reader_documents/features/documents/data/models/document_page_text.dart';

import '../contract/document_text_selection.dart';

enum SelectionEdge { start, end }

/// `page.text[start, end)` selected; [start] < [end].
final class PageTextSelection implements DocumentTextSelection {
  PageTextSelection._(this.page, this.start, this.end, this._selectAll);

  final DocumentPageText page;
  final int start;
  final int end;
  final VoidCallback _selectAll;

  String get text => page.text.substring(start, end);

  @override
  bool get isCopyAllowed => true;

  @override
  bool get hasSelectedText => true;

  @override
  bool get isSelectingAllText => start == 0 && end == page.text.length;

  @override
  Future<String> getSelectedText() async => text;

  @override
  void copyTextSelection() => Clipboard.setData(ClipboardData(text: text));

  /// Selects the whole page: a selection never spans pages, like the
  /// highlights made from it.
  @override
  void selectAllText() => _selectAll();

  @override
  DocumentHighlightDraft get highlightDraft => DocumentHighlightDraft(
    pageNumber: page.pageNumber,
    startIndex: start,
    endIndex: end,
    text: text,
    rects: page.rectsForRange(start, end),
  );
}

/// The text selection of a viewer whose pages expose [DocumentPageText]:
/// a word picked by a long press, grown by dragging, adjusted by its edges.
class PageTextSelectionController extends ChangeNotifier {
  PageTextSelection? _value;
  (int, int)? _anchor;

  PageTextSelection? get value => _value;

  /// Starts a selection on [word]; [extendTo] then grows it from the word.
  void selectWord(DocumentPageText page, DocumentTextWord word) {
    _anchor = (word.start, word.end);
    _set(page, word.start, word.end);
  }

  /// Grows the selection from the word picked by [selectWord] to [offset],
  /// in either direction.
  void extendTo(int offset) {
    final selection = _value;
    final anchor = _anchor;
    if (selection == null || anchor == null) return;
    _set(
      selection.page,
      math.min(anchor.$1, offset),
      math.max(anchor.$2, offset),
    );
  }

  /// Moves [edge] to [offset] and returns the edge being dragged from now
  /// on: dragging the start past the end turns it into the end.
  SelectionEdge moveEdge(SelectionEdge edge, int offset) {
    final selection = _value;
    if (selection == null) return edge;
    _anchor = null;
    final other = edge == SelectionEdge.start ? selection.end : selection.start;
    if (offset == other) return edge;
    _set(selection.page, math.min(offset, other), math.max(offset, other));
    return offset < other ? SelectionEdge.start : SelectionEdge.end;
  }

  void selectAll() {
    final selection = _value;
    if (selection == null || selection.page.text.isEmpty) return;
    _anchor = null;
    _set(selection.page, 0, selection.page.text.length);
  }

  void clear() {
    if (_value == null) return;
    _value = null;
    _anchor = null;
    notifyListeners();
  }

  void _set(DocumentPageText page, int start, int end) {
    if (start >= end) return;
    final current = _value;
    if (current != null &&
        current.page == page &&
        current.start == start &&
        current.end == end) {
      return;
    }
    _value = PageTextSelection._(page, start, end, selectAll);
    notifyListeners();
  }
}
