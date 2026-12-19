import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_chapters.dart';

import '../contract/document_viewer_controller.dart';
import 'document_page_bubble.dart';

class DocumentScrollActivity extends ChangeNotifier {
  void report(Offset delta) {
    if (delta.dy.abs() > delta.dx.abs()) notifyListeners();
  }
}

class DocumentFastScroller extends StatefulWidget {
  const DocumentFastScroller({
    required this.pages,
    required this.activity,
    super.key,
  });

  static const minPages = 5;
  static const width = 264.0;

  final DocumentPageNavigation pages;
  final DocumentScrollActivity activity;

  static bool suits(DocumentPageNavigation? pages) =>
      pages != null && pages.pageCount >= minPages;

  @override
  State<DocumentFastScroller> createState() => _DocumentFastScrollerState();
}

class _DocumentFastScrollerState extends State<DocumentFastScroller> {
  static const _idle = Duration(milliseconds: 1500);
  static const _pillWidth = 72.0;
  static const _pill = Size(_pillWidth, 40);
  static const _hit = Size(_pillWidth, 48);
  static const _edge = AppSpacing.sm;
  static const _bubbleGap = AppSpacing.sm;
  static const _bubbleHeight = 64.0;
  static const _tick = Size(8, 2);
  static const _trackFromEdge = _edge + _pillWidth / 2;

  Timer? _hideTimer;
  bool _visible = false;
  bool _dragging = false;
  int? _lastPage;
  int? _dragPage;
  late DocumentChapters _chapters;

  DocumentPageNavigation get _pages => widget.pages;

  @override
  void initState() {
    super.initState();
    widget.activity.addListener(_reveal);
    _attach();
  }

  @override
  void didUpdateWidget(DocumentFastScroller oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.activity, widget.activity)) {
      oldWidget.activity.removeListener(_reveal);
      widget.activity.addListener(_reveal);
    }
    if (identical(oldWidget.pages, widget.pages)) return;
    oldWidget.pages.removeListener(_onPagesChanged);
    _attach();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    widget.activity.removeListener(_reveal);
    _pages.removeListener(_onPagesChanged);
    super.dispose();
  }

  void _attach() {
    _lastPage = _pages.currentPage;
    _chapters = DocumentChapters(_pages.outline);
    _pages.addListener(_onPagesChanged);
  }

  void _onPagesChanged() {
    final page = _pages.currentPage;
    final moved = page != null && _lastPage != null && page != _lastPage;
    _lastPage = page;
    if (moved) _reveal();
  }

  void _reveal() {
    if (!_visible) setState(() => _visible = true);
    _scheduleHide();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (_dragging) return;
    _hideTimer = Timer(_idle, () {
      if (mounted) setState(() => _visible = false);
    });
  }

  double _fractionOf(int page) =>
      _pages.pageCount > 1 ? (page - 1) / (_pages.pageCount - 1) : 0;

  void _startDrag(DragStartDetails details) {
    _hideTimer?.cancel();
    setState(() {
      _dragging = true;
      _visible = true;
    });
  }

  void _seek(Offset global) {
    final box = context.findRenderObject();
    if (box is! RenderBox) return;
    final travel = box.size.height - _hit.height;
    if (travel <= 0) return;
    final dy = box.globalToLocal(global).dy - _hit.height / 2;
    final fraction = (dy / travel).clamp(0.0, 1.0);
    final page = (fraction * (_pages.pageCount - 1)).round() + 1;
    if (page == _dragPage) return;
    setState(() => _dragPage = page);
    _pages.goToPage(page);
  }

  void _endDrag() {
    setState(() {
      _dragging = false;
      _dragPage = null;
    });
    _scheduleHide();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final page = _dragPage ?? _pages.currentPage ?? 1;
    final shown = _visible || _dragging;

    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final travel = (height - _hit.height).clamp(0.0, double.infinity);
        double centerOf(int page) =>
            _fractionOf(page) * travel + _hit.height / 2;
        final thumbTop = centerOf(page) - _hit.height / 2;
        final bubbleTop = (centerOf(page) - _bubbleHeight / 2)
            .clamp(0.0, (height - _bubbleHeight).clamp(0.0, height))
            .toDouble();

        return IgnorePointer(
          ignoring: !shown,
          child: AppReveal(
            visible: shown,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (_dragging) ...[
                  Positioned(
                    right: _trackFromEdge - 1,
                    top: _hit.height / 2,
                    bottom: _hit.height / 2,
                    width: 2,
                    child: ColoredBox(color: palette.rule),
                  ),
                  for (final chapter in _chapters.topLevel)
                    Positioned(
                      right: _trackFromEdge - _tick.width / 2,
                      top: centerOf(chapter.pageNumber) - _tick.height / 2,
                      child: Container(
                        width: _tick.width,
                        height: _tick.height,
                        color: palette.ink3,
                      ),
                    ),
                  Positioned(
                    right: _edge + _pill.width + _bubbleGap,
                    top: bubbleTop,
                    child: DocumentPageBubble(
                      controller: _pages,
                      page: page,
                      chapter: _chapters.at(page)?.title,
                      thumbnail: false,
                    ),
                  ),
                ],
                Positioned(
                  key: const ValueKey('documentFastScrollHandle'),
                  right: _edge,
                  top: thumbTop,
                  width: _hit.width,
                  height: _hit.height,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onVerticalDragStart: _startDrag,
                    onVerticalDragUpdate: (details) =>
                        _seek(details.globalPosition),
                    onVerticalDragEnd: (_) => _endDrag(),
                    onVerticalDragCancel: _endDrag,
                    child: Center(
                      child: _HandlePill(page: page, size: _pill),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HandlePill extends StatelessWidget {
  const _HandlePill({required this.page, required this.size});

  static const _iconSize = 14.0;

  final int page;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final palette = tokens.palette;

    return Container(
      width: size.width,
      height: size.height,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: palette.ink,
        borderRadius: context.tokens.radii.pill,
        boxShadow: tokens.elevation.pop,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.xs,
          children: [
            Icon(
              AppIcons.chevronsUpDown,
              size: _iconSize,
              color: palette.onInk.withValues(alpha: 0.72),
            ),
            Text(
              '$page',
              style: AppTextStyles.meta.copyWith(
                fontWeight: FontWeight.w600,
                color: palette.onInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
