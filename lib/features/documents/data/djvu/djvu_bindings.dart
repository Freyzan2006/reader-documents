/// Raw bindings to the DjVu decoder built from `rust/` by `hook/build.dart`.
///
/// Every call is synchronous and can take hundreds of milliseconds on a slow
/// phone, so only [DjvuWorker]'s isolate may call these.
@DefaultAsset(
  'package:reader_documents/features/documents/data/djvu/djvu_bindings.dart',
)
library;

import 'dart:ffi';

import 'package:ffi/ffi.dart';

final class DjvuDocHandle extends Opaque {}

final class DjvuPixmapHandle extends Opaque {}

@Native<Pointer<DjvuDocHandle> Function(Pointer<Utf8>)>(symbol: 'rdjvu_open')
external Pointer<DjvuDocHandle> rdjvuOpen(Pointer<Utf8> path);

@Native<Void Function(Pointer<DjvuDocHandle>)>(symbol: 'rdjvu_close')
external void rdjvuClose(Pointer<DjvuDocHandle> doc);

@Native<Int32 Function(Pointer<DjvuDocHandle>)>(symbol: 'rdjvu_page_count')
external int rdjvuPageCount(Pointer<DjvuDocHandle> doc);

@Native<Int32 Function(Pointer<DjvuDocHandle>, Pointer<Int32>, Size)>(
  symbol: 'rdjvu_page_sizes',
)
external int rdjvuPageSizes(
  Pointer<DjvuDocHandle> doc,
  Pointer<Int32> out,
  int length,
);

@Native<
  Pointer<DjvuPixmapHandle> Function(Pointer<DjvuDocHandle>, Int32, Int32)
>(symbol: 'rdjvu_render')
external Pointer<DjvuPixmapHandle> rdjvuRender(
  Pointer<DjvuDocHandle> doc,
  int index,
  int width,
);

@Native<
  Pointer<DjvuPixmapHandle> Function(
    Pointer<DjvuDocHandle>,
    Int32,
    Int32,
    Int32,
    Int32,
    Int32,
  )
>(symbol: 'rdjvu_render_tile')
external Pointer<DjvuPixmapHandle> rdjvuRenderTile(
  Pointer<DjvuDocHandle> doc,
  int index,
  int width,
  int tileSize,
  int col,
  int row,
);

@Native<Int32 Function(Pointer<DjvuPixmapHandle>)>(symbol: 'rdjvu_pixmap_width')
external int rdjvuPixmapWidth(Pointer<DjvuPixmapHandle> pixmap);

@Native<Int32 Function(Pointer<DjvuPixmapHandle>)>(
  symbol: 'rdjvu_pixmap_height',
)
external int rdjvuPixmapHeight(Pointer<DjvuPixmapHandle> pixmap);

@Native<Pointer<Uint8> Function(Pointer<DjvuPixmapHandle>)>(
  symbol: 'rdjvu_pixmap_data',
)
external Pointer<Uint8> rdjvuPixmapData(Pointer<DjvuPixmapHandle> pixmap);

@Native<Void Function(Pointer<DjvuPixmapHandle>)>(symbol: 'rdjvu_pixmap_free')
external void rdjvuPixmapFree(Pointer<DjvuPixmapHandle> pixmap);

@Native<Pointer<Utf8> Function(Pointer<DjvuDocHandle>)>(
  symbol: 'rdjvu_outline_json',
)
external Pointer<Utf8> rdjvuOutlineJson(Pointer<DjvuDocHandle> doc);

@Native<Pointer<Utf8> Function(Pointer<DjvuDocHandle>, Int32)>(
  symbol: 'rdjvu_page_text_json',
)
external Pointer<Utf8> rdjvuPageTextJson(Pointer<DjvuDocHandle> doc, int index);

@Native<Void Function(Pointer<Utf8>)>(symbol: 'rdjvu_string_free')
external void rdjvuStringFree(Pointer<Utf8> value);
