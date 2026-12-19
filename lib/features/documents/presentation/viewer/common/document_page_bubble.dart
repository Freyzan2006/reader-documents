import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../contract/document_viewer_controller.dart';

class DocumentPageBubble extends StatelessWidget {
  const DocumentPageBubble({
    required this.controller,
    required this.page,
    required this.chapter,
    required this.thumbnail,
    this.width,
    super.key,
  });

  static const maxWidth = 184.0;
  static const _thumbnailSize = Size(60, 78);

  static double widthFor(double available) =>
      available.clamp(0.0, maxWidth).toDouble();

  final DocumentPageNavigation controller;
  final int page;
  final String? chapter;
  final bool thumbnail;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;
    final l10n = AppLocalizations.of(context)!;
    final caption = chapter ?? l10n.pageJumpOf(controller.pageCount);
    final details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$page',
          style: AppTextStyles.numeral.copyWith(color: palette.onInk),
        ),
        Text(
          caption,
          maxLines: thumbnail ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.caption.copyWith(
            color: palette.onInk.withValues(alpha: 0.72),
          ),
        ),
      ],
    );

    return IgnorePointer(
      child: Container(
        width: width,
        constraints: const BoxConstraints(maxWidth: maxWidth),
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: palette.ink,
          borderRadius: context.tokens.radii.md,
          boxShadow: context.tokens.elevation.pop,
        ),
        child: Row(
          mainAxisSize: width == null ? MainAxisSize.min : MainAxisSize.max,
          spacing: AppSpacing.md,
          children: [
            if (thumbnail)
              _PageThumbnail(
                controller: controller,
                page: page,
                size: _thumbnailSize,
              ),
            if (width == null)
              Flexible(child: details)
            else
              Expanded(child: details),
          ],
        ),
      ),
    );
  }
}

class _PageThumbnail extends StatelessWidget {
  const _PageThumbnail({
    required this.controller,
    required this.page,
    required this.size,
  });

  final DocumentPageNavigation controller;
  final int page;
  final Size size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    key: const ValueKey('documentPagePreview'),
    borderRadius: context.tokens.radii.sm,
    child: SizedBox.fromSize(
      size: size,
      child: ColoredBox(
        color: context.tokens.palette.paper,
        child: controller.buildPageThumbnail(
          context,
          page,
          isCurrent: page == controller.currentPage,
        ),
      ),
    ),
  );
}
