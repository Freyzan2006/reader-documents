import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:reader_documents/features/documents/application/search/document_text_search.dart';
import 'package:reader_documents/features/documents/data/models/document_page_text.dart';
import 'package:reader_documents/features/documents/data/models/document_rect.dart';
import 'package:reader_documents/features/documents/data/text/document_text_source.dart';

import '../contract/document_viewer_controller.dart';

/// A box to paint over a page for a search match.
typedef DocumentMatchHighlight = ({DocumentRect rect, bool active});

/// Text search for any viewer whose document is a [DocumentTextSource]:
/// loads every page's text once, finds matches across the document and
/// moves through them. The viewer paints [highlightsOn] and scrolls to what
/// [reveal] is given.
class TextSearchSession extends DocumentSearchSession {
  TextSearchSession({
    required this.source,
    required this.currentPage,
    required this.reveal,
  });

  /// Pages whose text is requested at once while preparing.
  static const _batch = 16;

  final DocumentTextSource source;
  final int? Function() currentPage;
  final void Function(int pageNumber, DocumentRect rect) reveal;

  List<DocumentPageText>? _pages;
  Future<void>? _preparing;
  String _query = '';
  List<DocumentTextMatch> _matches = const [];
  Map<int, List<int>> _matchesByPage = const {};
  int? _current;
  var _hasNoText = false;
  var _loadFailureLogged = false;
  var _disposed = false;

  @override
  bool get isPreparing => _preparing != null && _pages == null;

  @override
  bool get hasNoText => _hasNoText;

  @override
  bool get hasMatches => _matches.isNotEmpty;

  @override
  int? get currentIndex => _current;

  @override
  int get matchCount => _matches.length;

  @override
  Future<void> prepare() => _preparing ??= _load();

  Future<void> _load() async {
    _notify();
    final pages = <DocumentPageText>[];
    for (var first = 1; first <= source.pageCount; first += _batch) {
      final last = (first + _batch - 1).clamp(1, source.pageCount);
      pages.addAll(
        await Future.wait([
          for (var page = first; page <= last; page++) _pageText(page),
        ]),
      );
      if (_disposed) return;
    }
    _pages = pages;
    _hasNoText = pages.every((page) => page.words.isEmpty);
    if (_query.isNotEmpty) {
      _search();
    } else {
      _notify();
    }
  }

  /// An unreadable page counts as one without text. The first failure is
  /// logged: when every page fails (a decoder fault), the search would
  /// otherwise look like a document without text.
  Future<DocumentPageText> _pageText(int page) async {
    try {
      return await source.pageText(page);
    } catch (error) {
      if (!_loadFailureLogged) {
        _loadFailureLogged = true;
        debugPrint('Text search: cannot read page $page: $error');
      }
      return DocumentPageText.empty(page);
    }
  }

  @override
  void startTextSearch(String text) {
    _query = text;
    if (_pages == null) {
      unawaited(prepare());
      return;
    }
    _search();
  }

  void _search() {
    _matches = findTextMatches(_query, _pages!);
    final byPage = <int, List<int>>{};
    for (final (index, match) in _matches.indexed) {
      (byPage[match.pageNumber] ??= []).add(index);
    }
    _matchesByPage = byPage;
    final page = currentPage() ?? 1;
    final next = _matches.indexWhere((match) => match.pageNumber >= page);
    _current = _matches.isEmpty ? null : (next < 0 ? 0 : next);
    _revealCurrent();
    _notify();
  }

  @override
  void resetTextSearch() {
    _query = '';
    _matches = const [];
    _matchesByPage = const {};
    _current = null;
    _notify();
  }

  @override
  void goToNextMatch() => _step(1);

  @override
  void goToPrevMatch() => _step(-1);

  void _step(int delta) {
    final current = _current;
    if (current == null) return;
    _current = (current + delta) % _matches.length;
    _revealCurrent();
    _notify();
  }

  void _revealCurrent() {
    final current = _current;
    if (current == null) return;
    final match = _matches[current];
    final rects = _rectsOf(match);
    if (rects.isNotEmpty) {
      reveal(match.pageNumber, DocumentRect.boundingRect(rects));
    }
  }

  List<DocumentRect> _rectsOf(DocumentTextMatch match) =>
      _pages![match.pageNumber - 1].rectsForRange(match.start, match.end);

  /// Boxes of the matches on [pageNumber]; the current match is `active`.
  List<DocumentMatchHighlight> highlightsOn(int pageNumber) {
    final indices = _matchesByPage[pageNumber];
    if (indices == null) return const [];
    return [
      for (final index in indices)
        for (final rect in _rectsOf(_matches[index]))
          (rect: rect, active: index == _current),
    ];
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
