import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/djvu/djvu_document.dart';
import 'package:reader_documents/features/documents/data/djvu/djvu_worker.dart';
import 'package:reader_documents/features/documents/data/djvu/djvu_workers.dart';

import '../common/document_loading_overlay.dart';
import '../contract/document_viewer.dart';
import 'djvu_document_viewer_controller.dart';
import 'djvu_page_image.dart';
import 'djvu_page_layout.dart';

/// Shows a DjVu document as a vertical strip of pages, each decoded natively
/// when it nears the screen. Text selection, search and highlights are not
/// available yet; the callbacks for them are ignored.
class DjvuDocumentViewer extends DocumentViewer {
  const DjvuDocumentViewer({
    required super.file,
    required super.initialPageNumber,
    required super.highlights,
    required super.onPageChanged,
    required super.onReady,
    required super.onBackgroundTap,
    required super.passwordProvider,
    required super.buildContextMenu,
    required super.buildMagnifier,
    required super.buildErrorBanner,
    required super.buildLoadingBanner,
    super.key,
  });

  @override
  State<DjvuDocumentViewer> createState() => _DjvuDocumentViewerState();
}

class _DjvuDocumentViewerState extends State<DjvuDocumentViewer> {
  /// Pages this many viewport heights above and below the screen are
  /// decoded ahead of time.
  static const _cacheExtent = 0.75;

  /// Render widths snap to this step so small zoom changes reuse an image.
  static const _renderWidthStep = 128;

  /// Upper bound on one decoded page, about 32 MB of RGBA. Deeper zoom
  /// stretches this image until tiled rendering lands.
  static const _maxRenderPixels = 8 * 1024 * 1024;

  DjvuDocument? _document;
  DjvuDocumentViewerController? _controller;
  Object? _error;
  DjvuPageLayout? _layout;
  Size? _viewport;
  var _readyReported = false;
  var _gestureActive = false;

  /// The zoom pages are decoded for; it follows the live zoom only when a
  /// gesture ends, so a pinch does not queue a render per frame.
  var _renderZoom = 1.0;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  Future<void> _open() async {
    try {
      final worker = await DjvuWorkers.viewer;
      final document = await DjvuDocument.open(worker, widget.file.path);
      if (!mounted) {
        document.close();
        return;
      }
      setState(() {
        _document = document;
        _controller = DjvuDocumentViewerController(
          document: document,
          onPageChanged: widget.onPageChanged,
        )..addListener(_onControllerChanged);
      });
    } catch (error, stack) {
      // An unreadable file is the reader's problem and gets the error
      // banner only; a failing decoder is a bug worth logging.
      final badFile = error is DjvuOpenException && error.cause == null;
      if (!badFile) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'djvu viewer',
            context: ErrorDescription('while opening ${widget.file.path}'),
          ),
        );
      }
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  void dispose() {
    _controller
      ?..removeListener(_onControllerChanged)
      ..dispose();
    _document?.close();
    super.dispose();
  }

  void _onControllerChanged() {
    // Page and zoom changes from the toolbar arrive without a gesture.
    final controller = _controller!;
    if (!_gestureActive && controller.zoom != _renderZoom) {
      setState(() => _renderZoom = controller.zoom);
    }
  }

  void _onInteractionStart(ScaleStartDetails details) => _gestureActive = true;

  void _onInteractionEnd(ScaleEndDetails details) {
    _gestureActive = false;
    final zoom = _controller?.zoom ?? 1;
    if (zoom != _renderZoom) setState(() => _renderZoom = zoom);
  }

  /// Applies a new viewport after this frame: moving the transform during
  /// build would notify the screen while it is building.
  void _scheduleGeometry(DjvuPageLayout layout, Size viewport) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = _controller;
      if (!mounted || controller == null || _layout != layout) return;
      controller.updateGeometry(layout, viewport);
      if (!_readyReported) {
        _readyReported = true;
        unawaited(controller.goToPage(widget.initialPageNumber));
        widget.onReady(controller);
      }
    });
  }

  int _renderWidth(int index, double pageWidth) {
    final (sourceWidth, sourceHeight) = _document!.pageSizes[index];
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final wanted = pageWidth * _renderZoom * pixelRatio;
    final snapped = ((wanted / _renderWidthStep).ceil() * _renderWidthStep)
        .toDouble();
    final pixelCap = math.sqrt(_maxRenderPixels * sourceWidth / sourceHeight);
    return math
        .min(snapped, math.min(pixelCap, sourceWidth.toDouble()))
        .round()
        .clamp(1, 1 << 15);
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return widget.buildErrorBanner(
        context,
        isPasswordProtected: false,
        onBack: () => Navigator.of(context).pop(),
      );
    }
    final document = _document;
    final controller = _controller;
    if (document == null || controller == null) {
      return DocumentLoadingOverlay(banner: widget.buildLoadingBanner(context));
    }

    return ColoredBox(
      color: context.tokens.palette.paper,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final viewport = constraints.biggest;
          final pages = _layout?.size.width == viewport.width
              ? _layout!
              : _layout = DjvuPageLayout.compute(
                  pageSizes: document.pageSizes,
                  viewportWidth: viewport.width,
                );
          if (viewport != _viewport) {
            _viewport = viewport;
            _scheduleGeometry(pages, viewport);
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onBackgroundTap,
            child: InteractiveViewer(
              transformationController: controller.transform,
              constrained: false,
              minScale: controller.minZoom,
              maxScale: controller.maxZoom,
              boundaryMargin: EdgeInsets.zero,
              onInteractionStart: _onInteractionStart,
              onInteractionEnd: _onInteractionEnd,
              child: SizedBox.fromSize(
                size: pages.size,
                child: ListenableBuilder(
                  listenable: controller.transform,
                  builder: (context, _) => _buildPages(pages, controller),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPages(
    DjvuPageLayout layout,
    DjvuDocumentViewerController controller,
  ) {
    final visible = controller.layout == null
        ? Rect.fromLTWH(0, 0, layout.size.width, layout.size.width * 2)
        : controller.visibleRect;
    final extent = visible.height * _cacheExtent;
    final range = layout.pagesBetween(
      visible.top - extent,
      visible.bottom + extent,
    );
    return Stack(
      children: [
        if (range != null)
          for (var index = range.first; index <= range.last; index++)
            Positioned.fromRect(
              key: ValueKey(index),
              rect: layout.pages[index],
              child: DjvuPageImage(
                document: _document!,
                pageIndex: index,
                renderWidth: _renderWidth(index, layout.pages[index].width),
              ),
            ),
      ],
    );
  }
}
