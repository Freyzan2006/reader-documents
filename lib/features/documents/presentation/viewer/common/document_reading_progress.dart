import '../contract/document_viewer_controller.dart';

class DocumentReadingProgress {
  const DocumentReadingProgress({required this.fraction, required this.label});

  static DocumentReadingProgress? of(DocumentViewerController controller) {
    final pages = controller.pageNavigation;
    final page = pages?.currentPage;
    if (pages != null && page != null && pages.pageCount > 1) {
      return DocumentReadingProgress(
        fraction: (page - 1) / (pages.pageCount - 1),
        label: '$page / ${pages.pageCount}',
      );
    }
    final scroll = controller.scrollNavigation;
    if (scroll != null && scroll.canSeekReadingProgress) {
      final fraction = scroll.readProgress.clamp(0.0, 1.0);
      return DocumentReadingProgress(
        fraction: fraction,
        label: '${(fraction * 100).round()}%',
      );
    }
    return null;
  }

  final double fraction;
  final String label;
}
