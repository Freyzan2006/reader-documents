import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/presentation/viewer/djvu/djvu_page_layout.dart';

void main() {
  // Pages 100 wide in a 120-wide viewport with 10 margins and gaps.
  final layout = DjvuPageLayout.compute(
    pageSizes: const [(200, 300), (400, 200), (100, 100)],
    viewportWidth: 120,
    margin: 10,
    gap: 10,
  );

  test('stacks pages at the viewport width, keeping each aspect ratio', () {
    expect(layout.pages, const [
      Rect.fromLTWH(10, 10, 100, 150),
      Rect.fromLTWH(10, 170, 100, 50),
      Rect.fromLTWH(10, 230, 100, 100),
    ]);
    expect(layout.size, const Size(120, 340));
  });

  test('finds the pages inside a vertical span', () {
    expect(layout.pagesBetween(0, 5), isNull);
    expect(layout.pagesBetween(0, 15), (first: 0, last: 0));
    expect(layout.pagesBetween(100, 200), (first: 0, last: 1));
    expect(layout.pagesBetween(165, 168), isNull);
    expect(layout.pagesBetween(200, 1000), (first: 1, last: 2));
    expect(layout.pagesBetween(335, 1000), isNull);
  });

  test('a gap belongs to the page after it', () {
    expect(layout.pageAt(0), 0);
    expect(layout.pageAt(159), 0);
    expect(layout.pageAt(165), 1);
    expect(layout.pageAt(250), 2);
    expect(layout.pageAt(10000), 2);
  });

  test('an empty document has no pages to show', () {
    final empty = DjvuPageLayout.compute(
      pageSizes: const [],
      viewportWidth: 100,
    );
    expect(empty.pagesBetween(0, 100), isNull);
    expect(empty.pageAt(50), 0);
  });
}
