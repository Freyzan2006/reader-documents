import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../application/library_downloads_notifier.dart';
import '../application/library_providers.dart';
import '../data/models/library_book.dart';
import '../data/models/library_format.dart';
import 'library_book_tile.dart';
import 'downloads/library_download_control.dart';
import 'library_errors.dart';

/// Lists a book's downloadable files. Downloads run in the background
/// ([libraryDownloadsProvider]), so the sheet can be closed at any time.
abstract final class LibraryBookSheet {
  static Future<void> show({
    required BuildContext context,
    required LibraryBook book,
    required String apiLabel,
  }) => AppSheet.showContent<void>(
    context: context,
    builder: (context, scrollController) => _LibraryBookSheetView(
      book: book,
      apiLabel: apiLabel,
      scrollController: scrollController,
    ),
  );
}

class _LibraryBookSheetView extends ConsumerWidget {
  const _LibraryBookSheetView({
    required this.book,
    required this.apiLabel,
    required this.scrollController,
  });

  final LibraryBook book;
  final String apiLabel;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final files = ref.watch(libraryFilesProvider(book));
    final details = [
      if (book.authors.isNotEmpty) book.authors.join(', '),
      ?book.year,
      apiLabel,
    ].join(' · ');

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [
              LibraryCover(url: book.coverUrl),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    AppText(
                      l10n.libraryFilesTitle,
                      variant: AppTextVariant.title,
                    ),
                    AppText(
                      book.title,
                      variant: AppTextVariant.annotation,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    AppText(
                      details,
                      variant: AppTextVariant.meta,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: switch (files) {
            AsyncData(value: final list) when list.isEmpty => AppEmptyState(
              icon: AppIcons.fileWarning,
              message: l10n.libraryFilesEmpty,
            ),
            AsyncData(value: final list) => ListView(
              controller: scrollController,
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              children: [
                if (list.any((file) => file.format == LibraryFormat.djvu))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.sm,
                    ),
                    child: AppAlert(title: Text(l10n.libraryDjvuNotice)),
                  ),
                AppListGroup(
                  framed: false,
                  children: [
                    for (final file in list) _FileRow(book: book, file: file),
                  ],
                ),
              ],
            ),
            AsyncError(:final error) => Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: AppAlert(
                variant: AppAlertVariant.destructive,
                title: Text(l10n.libraryFilesError),
                subtitle: Text(libraryErrorMessage(l10n, error)),
                action: AppButton(
                  size: AppButtonSize.sm,
                  variant: AppButtonVariant.outline,
                  mainAxisSize: MainAxisSize.min,
                  onPressed: () => ref.invalidate(libraryFilesProvider(book)),
                  child: Text(l10n.retry),
                ),
              ),
            ),
            _ => const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: AppSpinner()),
            ),
          },
        ),
      ],
    );
  }
}

class _FileRow extends ConsumerWidget {
  const _FileRow({required this.book, required this.file});

  final LibraryBook book;
  final LibraryFile file;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final failed = ref.watch(
      libraryDownloadsProvider.select(
        (downloads) =>
            downloads[file.key]?.status == LibraryDownloadStatus.failed,
      ),
    );
    final size = file.sizeBytes;

    return AppListRow(
      title: file.name,
      subtitle: [
        file.format.label,
        size == null ? l10n.libraryUnknownSize : DocumentFile.formatBytes(size),
        if (failed) l10n.libraryDownloadFailed,
      ].join(' · '),
      leading: AppIcons.fileText,
      trailing: LibraryDownloadControl(book: book, file: file),
    );
  }
}
