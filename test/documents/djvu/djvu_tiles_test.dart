import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/presentation/viewer/djvu/djvu_tiles.dart';

void main() {
  group('djvuTileRenderWidth', () {
    int? width(double zoom, {int source = 5000}) =>
        djvuTileRenderWidth(zoom: zoom, screenWidth: 1000, sourceWidth: source);

    test('is not needed up to the threshold', () {
      expect(width(1), isNull);
      expect(width(djvuTileZoomThreshold), isNull);
    });

    test('snaps the zoom up to steps of √2', () {
      expect(width(1.3), 1414);
      expect(width(1.414), 1414);
      expect(width(1.5), 2000);
      expect(width(2), 2000);
      expect(width(3.9), 4000);
    });

    test('stops at the scan width', () {
      expect(width(4, source: 2500), 2500);
    });

    test('is not needed when the scan has no more detail', () {
      expect(width(3, source: 1100), isNull);
    });
  });

  group('djvuVisibleTiles', () {
    // A 100×150 page at (10, 20), rendered 400 wide (600 tall) in 256 tiles:
    // a 2×3 grid whose last column and row are clipped.
    List<DjvuTileSlot> tiles(Rect visible) => djvuVisibleTiles(
      page: const Rect.fromLTWH(10, 20, 100, 150),
      visible: visible,
      renderWidth: 400,
      sourceSize: (800, 1200),
      tileSize: 256,
    );

    test('covers the whole page when all of it is visible', () {
      final slots = tiles(const Rect.fromLTWH(0, 0, 500, 500));
      expect(slots.map((s) => (s.tile.col, s.tile.row)), [
        (0, 0),
        (1, 0),
        (0, 1),
        (1, 1),
        (0, 2),
        (1, 2),
      ]);
      expect(slots.first.rect, const Rect.fromLTWH(0, 0, 64, 64));
      expect(slots.last.rect, const Rect.fromLTRB(64, 128, 100, 150));
    });

    test('picks only the tiles under the visible area', () {
      // Page-local x 70..90, y 70..100 → output 280..360, 280..400.
      final slots = tiles(const Rect.fromLTRB(80, 90, 100, 120));
      expect(slots.map((s) => (s.tile.col, s.tile.row)), [(1, 1)]);
    });

    test('is empty when the page is off screen', () {
      expect(tiles(const Rect.fromLTWH(0, 500, 100, 100)), isEmpty);
    });
  });
}
