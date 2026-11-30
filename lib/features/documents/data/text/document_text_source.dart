import '../models/document_page_text.dart';

/// A document whose text can be read page by page, whatever its format.
/// Search, and later selection, are built on this rather than on a format.
abstract interface class DocumentTextSource {
  int get pageCount;

  /// The text of page [pageNumber] (1-based); empty for a page without text.
  Future<DocumentPageText> pageText(int pageNumber);
}
