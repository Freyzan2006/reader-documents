import 'dart:math' as math;
import 'dart:ui';

import 'package:reader_documents/features/documents/data/djvu/djvu_worker.dart';

/// Below this zoom the whole-page image is sharp enough on its own.
const djvuTileZoomThreshold = 1.25;

/// The render width tiles are decoded at for [zoom], or null when the
/// whole-page image suffices: below [djvuTileZoomThreshold], or when the
/// scan has no more detail than that image already shows.
///
/// [screenWidth] is the page's on-screen width in device pixels at zoom 1.
/// The zoom snaps up to steps of √2 (1.41, 2, 2.83, 4, ...) so a small
/// change of zoom reuses the tiles already decoded, and never exceeds the
/// scan's own width: past it, decoding adds pixels but no detail.
int? djvuTileRenderWidth({
  required double zoom,
  required double screenWidth,
  required int sourceWidth,
}) {
  if (zoom <= djvuTileZoomThreshold) return null;
  final step = math.pow(2, (math.log(zoom) / math.ln2 * 2).ceil() / 2);
  final width = math.min((screenWidth * step).round(), sourceWidth);
  return width > screenWidth * djvuTileZoomThreshold ? width : null;
}

/// A tile to draw and where it goes, in the page's layout coordinates.
typedef DjvuTileSlot = ({DjvuTile tile, Rect rect});

/// The tiles of a page rendered at [renderWidth] that intersect [visible].
///
/// [page] and [visible] are in document layout coordinates; each slot's rect
/// is relative to the page's top left. The page render is
/// `renderWidth × round(renderWidth * sourceHeight / sourceWidth)` pixels,
/// split into [tileSize]-square tiles clipped at its edges.
List<DjvuTileSlot> djvuVisibleTiles({
  required Rect page,
  required Rect visible,
  required int renderWidth,
  required (int, int) sourceSize,
  int tileSize = 512,
}) {
  final area = page.intersect(visible);
  if (area.isEmpty) return const [];
  final (sourceWidth, sourceHeight) = sourceSize;
  final outputWidth = renderWidth;
  final outputHeight = (renderWidth * sourceHeight / sourceWidth).round();
  final scale = renderWidth / page.width;
  final cols = (outputWidth / tileSize).ceil();
  final rows = (outputHeight / tileSize).ceil();

  int first(double offset, int count) =>
      (offset * scale / tileSize).floor().clamp(0, count - 1);
  int last(double offset, int count) =>
      ((offset * scale / tileSize).ceil() - 1).clamp(0, count - 1);

  final left = area.left - page.left;
  final top = area.top - page.top;
  return [
    for (
      var row = first(top, rows);
      row <= last(area.bottom - page.top, rows);
      row++
    )
      for (
        var col = first(left, cols);
        col <= last(area.right - page.left, cols);
        col++
      )
        (
          tile: (size: tileSize, col: col, row: row),
          rect: Rect.fromLTRB(
            col * tileSize / scale,
            row * tileSize / scale,
            math.min((col + 1) * tileSize, outputWidth) / scale,
            math.min((row + 1) * tileSize, outputHeight) / scale,
          ),
        ),
  ];
}
