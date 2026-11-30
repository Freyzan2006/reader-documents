import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/djvu/djvu_document.dart';
import 'package:reader_documents/features/documents/data/djvu/djvu_worker.dart';

Future<ui.Image> djvuRasterToImage(DjvuRaster raster) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(raster.rgba);
  final descriptor = ui.ImageDescriptor.raw(
    buffer,
    width: raster.width,
    height: raster.height,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await descriptor.instantiateCodec();
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
  }
}

/// One DjVu page decoded at [renderWidth] pixels and stretched to fill its
/// box. A new [renderWidth] keeps the current image on screen until the
/// sharper one is ready.
///
/// With a [tile], only that tile of the page render is shown, and nothing
/// at all until it is decoded or if it fails: tiles sit over the whole-page
/// image, which stays visible through them.
class DjvuPageImage extends StatefulWidget {
  const DjvuPageImage({
    required this.document,
    required this.pageIndex,
    required this.renderWidth,
    this.tile,
    this.fit = BoxFit.fill,
    super.key,
  });

  final DjvuDocument document;
  final int pageIndex;
  final int renderWidth;
  final DjvuTile? tile;
  final BoxFit fit;

  @override
  State<DjvuPageImage> createState() => _DjvuPageImageState();
}

class _DjvuPageImageState extends State<DjvuPageImage> {
  ui.Image? _image;
  Task<DjvuRaster>? _job;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    _request();
  }

  @override
  void didUpdateWidget(covariant DjvuPageImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.document != widget.document ||
        oldWidget.pageIndex != widget.pageIndex ||
        oldWidget.tile != widget.tile) {
      _replaceImage(null);
      _request();
    } else if (oldWidget.renderWidth != widget.renderWidth) {
      _request();
    }
  }

  @override
  void dispose() {
    _job?.cancel();
    _image?.dispose();
    super.dispose();
  }

  void _request() {
    _job?.cancel();
    final tile = widget.tile;
    final job = tile == null
        ? widget.document.renderPage(widget.pageIndex, widget.renderWidth)
        : widget.document.renderTile(
            widget.pageIndex,
            widget.renderWidth,
            tile,
          );
    _job = job;
    unawaited(_receive(job));
  }

  Future<void> _receive(Task<DjvuRaster> job) async {
    DjvuRaster? raster;
    var failed = false;
    try {
      raster = await job.result;
    } catch (_) {
      failed = true;
    }
    if (!mounted || job != _job) return;
    _job = null;
    if (raster == null) {
      // Null without an error means the task was cancelled, which only
      // happens once the page left the screen or the viewer closed.
      if (failed && _image == null) setState(() => _failed = true);
      return;
    }
    final image = await djvuRasterToImage(raster);
    if (!mounted || _job != null) {
      image.dispose();
      return;
    }
    _replaceImage(image);
  }

  void _replaceImage(ui.Image? image) {
    final previous = _image;
    setState(() {
      _image = image;
      _failed = false;
    });
    previous?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final image = _image;
    if (image != null) {
      return RawImage(
        image: image,
        fit: widget.fit,
        filterQuality: FilterQuality.medium,
      );
    }
    if (widget.tile != null) return const SizedBox.shrink();
    return ColoredBox(
      color: palette.sheet,
      child: _failed
          ? Center(child: Icon(AppIcons.fileWarning, color: palette.ink3))
          : const SizedBox.expand(),
    );
  }
}
