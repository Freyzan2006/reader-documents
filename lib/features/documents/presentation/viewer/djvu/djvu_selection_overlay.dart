import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

import '../common/page_mark_colors.dart';
import '../common/page_text_selection.dart';
import '../contract/document_text_selection.dart';
import 'djvu_document_viewer_controller.dart';

/// The selection's edge handles and its context menu, laid over the viewer
/// in screen space so neither scales with the zoom.
class DjvuSelectionOverlay extends StatefulWidget {
  const DjvuSelectionOverlay({
    required this.controller,
    required this.selection,
    required this.showMenu,
    required this.buildMenu,
    required this.onDragEdge,
    required this.onDragEnd,
    super.key,
  });

  final DjvuDocumentViewerController controller;
  final PageTextSelectionController selection;
  final bool showMenu;
  final Widget? Function(BuildContext context, DocumentTextSelection selection)
  buildMenu;

  /// An edge handle was dragged; the point is the text position under it,
  /// relative to the viewer. Returns the edge being dragged from now on.
  final SelectionEdge Function(SelectionEdge edge, Offset point) onDragEdge;

  final VoidCallback onDragEnd;

  @override
  State<DjvuSelectionOverlay> createState() => _DjvuSelectionOverlayState();
}

class _DjvuSelectionOverlayState extends State<DjvuSelectionOverlay> {
  static const _handleSize = AppSelectionHandle.dotSize;
  static const _handleHitSize = 44.0;
  static const _handleSlack = 16.0;

  SelectionEdge? _dragging;

  /// From the finger to the text position the handle marks, so the handle
  /// does not jump under the finger when a drag starts.
  Offset _grab = Offset.zero;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      widget.controller.transform,
      widget.selection,
    ]),
    builder: (context, _) {
      final selected = widget.selection.value;
      if (selected == null) return const SizedBox.shrink();
      final pageNumber = selected.page.pageNumber;
      final lines = [
        for (final rect in selected.page.rectsForRange(
          selected.start,
          selected.end,
        ))
          widget.controller.toViewport(
            widget.controller.fromPage(pageNumber, rect),
          ),
      ];
      if (lines.isEmpty) return const SizedBox.shrink();
      final bounds = lines.reduce((a, b) => a.expandToInclude(b));
      final menu = widget.showMenu && _dragging == null
          ? widget.buildMenu(context, selected)
          : null;

      return Stack(
        clipBehavior: Clip.none,
        children: [
          _handle(SelectionEdge.start, lines.first.bottomLeft, lines.first),
          _handle(SelectionEdge.end, lines.last.bottomRight, lines.last),
          if (menu != null)
            Positioned.fill(
              child: CustomSingleChildLayout(
                delegate: _MenuLayout(anchor: bounds, handleSize: _handleSize),
                child: menu,
              ),
            ),
        ],
      );
    },
  );

  /// A handle hanging below the [line] corner [anchor] it marks.
  Widget _handle(SelectionEdge edge, Offset anchor, Rect line) {
    final start = edge == SelectionEdge.start;
    final height = AppSelectionHandle.heightFor(line.height) + _handleSlack;
    return Positioned(
      left: anchor.dx - _handleHitSize / 2,
      top: start ? line.bottom - height : line.top,
      width: _handleHitSize,
      height: height,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (details) {
          // The text position sits half a line above the corner, inside it.
          final text = anchor - Offset(0, line.height / 2);
          setState(() {
            _dragging = edge;
            _grab = text - _local(details.globalPosition);
          });
        },
        onPanUpdate: (details) {
          final dragging = _dragging;
          if (dragging == null) return;
          _dragging = widget.onDragEdge(
            dragging,
            _local(details.globalPosition) + _grab,
          );
        },
        onPanEnd: (_) => _endDrag(),
        onPanCancel: _endDrag,
        child: Align(
          alignment: start ? Alignment.bottomCenter : Alignment.topCenter,
          child: AppSelectionHandle(
            kind: start
                ? AppSelectionHandleKind.start
                : AppSelectionHandleKind.end,
            lineHeight: line.height,
            color: PageMarkColors.handle,
          ),
        ),
      ),
    );
  }

  Offset _local(Offset global) =>
      (context.findRenderObject()! as RenderBox).globalToLocal(global);

  void _endDrag() {
    setState(() => _dragging = null);
    widget.onDragEnd();
  }
}

/// Puts the menu above the selection, or below its handles when there is
/// no room above, kept inside the viewer.
class _MenuLayout extends SingleChildLayoutDelegate {
  const _MenuLayout({required this.anchor, required this.handleSize});

  static const _gap = 8.0;

  final Rect anchor;
  final double handleSize;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().deflate(const EdgeInsets.all(_gap));

  @override
  Offset getPositionForChild(Size size, Size child) {
    final above = anchor.top - _gap - child.height;
    final below = anchor.bottom + handleSize + _gap;
    final top = above >= _gap
        ? above
        : math.min(below, size.height - child.height - _gap);
    final left = (anchor.center.dx - child.width / 2)
        .clamp(_gap, math.max(_gap, size.width - child.width - _gap))
        .toDouble();
    return Offset(left, math.max(_gap, top));
  }

  @override
  bool shouldRelayout(_MenuLayout old) =>
      old.anchor != anchor || old.handleSize != handleSize;
}
