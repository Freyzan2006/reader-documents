import 'dart:math' as math;
import 'dart:ui';

/// Where every page sits in the unzoomed document: pages stacked top to
/// bottom, each as wide as the viewport (minus margins), separated by [gap].
final class DjvuPageLayout {
  DjvuPageLayout._(this.pages, this.size);

  factory DjvuPageLayout.compute({
    required List<(int, int)> pageSizes,
    required double viewportWidth,
    double margin = 8,
    double gap = 8,
  }) {
    final pageWidth = math.max(1.0, viewportWidth - margin * 2);
    final pages = <Rect>[];
    var top = margin;
    for (final (width, height) in pageSizes) {
      final pageHeight = pageWidth * height / width;
      pages.add(Rect.fromLTWH(margin, top, pageWidth, pageHeight));
      top += pageHeight + gap;
    }
    final bottom = pages.isEmpty ? margin * 2 : top - gap + margin;
    return DjvuPageLayout._(pages, Size(viewportWidth, bottom));
  }

  final List<Rect> pages;

  /// The whole document, margins included.
  final Size size;

  int get pageCount => pages.length;

  /// Indices of the pages that intersect the vertical span [top]..[bottom].
  ({int first, int last})? pagesBetween(double top, double bottom) {
    if (pages.isEmpty || bottom < top) return null;
    final first = _firstEndingAfter(top);
    if (first >= pages.length || pages[first].top > bottom) return null;
    var last = first;
    while (last + 1 < pages.length && pages[last + 1].top <= bottom) {
      last++;
    }
    return (first: first, last: last);
  }

  /// The 0-based page a reader at vertical offset [y] is reading: the page
  /// under [y], or the next one when [y] falls in a gap.
  int pageAt(double y) =>
      math.min(_firstEndingAfter(y), math.max(0, pages.length - 1));

  int _firstEndingAfter(double y) {
    var low = 0;
    var high = pages.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (pages[mid].bottom <= y) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }
}
