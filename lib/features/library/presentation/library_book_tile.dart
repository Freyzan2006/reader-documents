import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/settings/application/settings_providers.dart';
import 'package:reader_documents/features/settings/data/app_settings.dart';

import '../data/models/library_book.dart';

/// A search result row: cover, title, authors/year, formats and source.
class LibraryBookTile extends StatelessWidget {
  const LibraryBookTile({
    required this.book,
    required this.apiLabel,
    required this.onTap,
    super.key,
  });

  static const coverWidth = 56.0;
  static const coverHeight = 78.0;

  final LibraryBook book;
  final String apiLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (book.authors.isNotEmpty) book.authors.take(2).join(', '),
      ?book.year,
    ].join(' · ');

    return AppTappable(
      onPressed: onTap,
      semanticsLabel: [book.title, details, apiLabel].join(', '),
      excludeChildSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.md,
          children: [
            LibraryCover(url: book.coverUrl),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  AppText(
                    book.title,
                    variant: AppTextVariant.item,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (details.isNotEmpty)
                    AppText(
                      details,
                      variant: AppTextVariant.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final format in book.formats)
                        AppBadge(
                          variant: AppBadgeVariant.secondary,
                          child: Text(format.label),
                        ),
                      AppText(apiLabel, variant: AppTextVariant.meta),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Book cover with a neutral placeholder while loading, on error, or when
/// the API has no cover.
///
/// Follows the same Appearance settings as document thumbnails — "Document
/// previews" resolved against "Graphics" — and when previews are off the
/// cover is not even requested from the network.
class LibraryCover extends ConsumerWidget {
  const LibraryCover({required this.url, super.key});

  final Uri? url;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.tokens.palette;
    final previews = ref.watch(
      settingsProvider.select(
        (settings) =>
            settings.value?.documentPreviews ??
            AppSettings.defaults.documentPreviews,
      ),
    );
    final placeholder = ColoredBox(
      color: palette.shade,
      child: Center(
        child: Icon(AppIcons.bookOpen, size: 20, color: palette.ink3),
      ),
    );
    final url = previews.enabled(context.tokens.graphics) ? this.url : null;

    return ClipRRect(
      borderRadius: context.tokens.radii.sm,
      child: SizedBox(
        width: LibraryBookTile.coverWidth,
        height: LibraryBookTile.coverHeight,
        child: url == null
            ? placeholder
            : Image.network(
                url.toString(),
                fit: BoxFit.cover,
                cacheWidth:
                    (LibraryBookTile.coverWidth *
                            MediaQuery.devicePixelRatioOf(context))
                        .round(),
                excludeFromSemantics: true,
                frameBuilder: (context, child, frame, _) =>
                    frame == null ? placeholder : child,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}
