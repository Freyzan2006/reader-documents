import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_chapters.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../contract/document_viewer_controller.dart';

class DocumentMinimap extends StatefulWidget {
  const DocumentMinimap({
    required this.controller,
    required this.bookmarkPages,
    required this.onDismiss,
    super.key,
  });

  final DocumentPageNavigation controller;
  final Set<int> bookmarkPages;
  final VoidCallback onDismiss;

  @override
  State<DocumentMinimap> createState() => _DocumentMinimapState();
}

class _DocumentMinimapState extends State<DocumentMinimap> {
  final _scroll = ScrollController();
  final _input = TextEditingController();
  late final _sections = _PageSection.split(
    DocumentChapters(widget.controller.outline),
    widget.controller.pageCount,
  );
  bool _revealed = false;

  @override
  void dispose() {
    _scroll.dispose();
    _input.dispose();
    super.dispose();
  }

  void _open(int page) {
    widget.controller.goToPage(page);
    widget.onDismiss();
  }

  void _revealCurrent(_PageGridGeometry geometry, double viewport) {
    if (_revealed) return;
    _revealed = true;
    final page = widget.controller.currentPage;
    if (page == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final position = _scroll.position;
      final offset =
          geometry.offsetOf(page, _sections) -
          (viewport - geometry.tileHeight) / 2;
      position.jumpTo(offset.clamp(0.0, position.maxScrollExtent));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final count = widget.controller.pageCount;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: AppNumberInput(
            controller: _input,
            hint: l10n.minimapJumpToPageHint,
            min: 1,
            max: count,
            onSubmitted: (value) {
              if (value != null && value >= 1 && value <= count) _open(value);
            },
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final geometry = _PageGridGeometry(constraints.maxWidth);
              _revealCurrent(geometry, constraints.maxHeight);
              return ListenableBuilder(
                listenable: widget.controller,
                builder: (context, _) => CustomScrollView(
                  controller: _scroll,
                  slivers: [
                    for (final section in _sections) ...[
                      if (section.title case final title?)
                        SliverToBoxAdapter(
                          child: _SectionHeader(title: title, section: section),
                        ),
                      SliverPadding(
                        padding: geometry.sectionPadding,
                        sliver: SliverGrid(
                          gridDelegate: geometry.delegate,
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final page = section.first + index;
                            return _PageTile(
                              controller: widget.controller,
                              page: page,
                              current: page == widget.controller.currentPage,
                              bookmarked: widget.bookmarkPages.contains(page),
                              onTap: () => _open(page),
                            );
                          }, childCount: section.length),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PageSection {
  const _PageSection({
    required this.title,
    required this.first,
    required this.last,
  });

  final String? title;
  final int first;
  final int last;

  int get length => last - first + 1;

  static List<_PageSection> split(DocumentChapters chapters, int pageCount) {
    if (pageCount < 1) return const [];
    final starts = <int, String>{};
    for (final chapter in chapters.topLevel) {
      if (chapter.pageNumber >= 1 && chapter.pageNumber <= pageCount) {
        starts.putIfAbsent(chapter.pageNumber, () => chapter.title);
      }
    }
    if (starts.isEmpty) {
      return [_PageSection(title: null, first: 1, last: pageCount)];
    }
    final pages = starts.keys.toList()..sort();
    return [
      if (pages.first > 1)
        _PageSection(title: null, first: 1, last: pages.first - 1),
      for (final (index, start) in pages.indexed)
        _PageSection(
          title: starts[start],
          first: start,
          last: index + 1 < pages.length ? pages[index + 1] - 1 : pageCount,
        ),
    ];
  }
}

class _PageGridGeometry {
  _PageGridGeometry(this.width)
    : columns = math.max(3, (width / _targetTileWidth).floor());

  static const _targetTileWidth = 150.0;
  static const _aspectRatio = 0.7;
  static const _spacing = AppSpacing.sm;
  static const _inset = AppSpacing.md;
  static const headerHeight = 40.0;

  final double width;
  final int columns;

  double get tileHeight =>
      (width - _inset * 2 - _spacing * (columns - 1)) / columns / _aspectRatio;

  EdgeInsets get sectionPadding =>
      const EdgeInsets.fromLTRB(_inset, 0, _inset, AppSpacing.md);

  SliverGridDelegate get delegate => SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    mainAxisSpacing: _spacing,
    crossAxisSpacing: _spacing,
    childAspectRatio: _aspectRatio,
  );

  double _rowsExtent(int rows) =>
      rows <= 0 ? 0 : rows * tileHeight + (rows - 1) * _spacing;

  double offsetOf(int page, List<_PageSection> sections) {
    var offset = 0.0;
    for (final section in sections) {
      if (section.title != null) offset += headerHeight;
      if (page <= section.last) {
        final row = (page - section.first) ~/ columns;
        return offset + row * (tileHeight + _spacing);
      }
      offset +=
          _rowsExtent((section.length / columns).ceil()) +
          sectionPadding.bottom;
    }
    return offset;
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.section});

  final String title;
  final _PageSection section;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final range = section.length == 1
        ? '${section.first}'
        : '${section.first}–${section.last}';

    return SizedBox(
      height: _PageGridGeometry.headerHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Row(
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label.copyWith(
                  fontWeight: FontWeight.w600,
                  color: palette.ink,
                ),
              ),
            ),
            Text(
              range,
              style: AppTextStyles.meta.copyWith(color: palette.ink3),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageTile extends StatelessWidget {
  const _PageTile({
    required this.controller,
    required this.page,
    required this.current,
    required this.bookmarked,
    required this.onTap,
  });

  static const _bookmarkSize = 16.0;

  final DocumentPageNavigation controller;
  final int page;
  final bool current;
  final bool bookmarked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final radius = context.tokens.radii.md;

    return AppTappable(
      onPressed: onTap,
      selected: current,
      semanticsLabel: '$page',
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: current ? palette.ink : AppBorders.color(context),
            width: current ? AppBorderWidth.thick : AppBorderWidth.thin,
          ),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            children: [
              Positioned.fill(
                child: controller.buildPageThumbnail(
                  context,
                  page,
                  isCurrent: current,
                ),
              ),
              if (bookmarked)
                Positioned(
                  top: 0,
                  right: AppSpacing.sm,
                  child: Icon(
                    AppIcons.bookmark,
                    size: _bookmarkSize,
                    color: palette.ink,
                  ),
                ),
              Positioned(
                right: AppSpacing.xs,
                bottom: AppSpacing.xs,
                child: AppBadge(
                  variant: current
                      ? AppBadgeVariant.primary
                      : AppBadgeVariant.secondary,
                  child: Text('$page'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
