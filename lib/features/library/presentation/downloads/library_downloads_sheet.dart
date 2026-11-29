import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/library_downloads_notifier.dart';
import '../library_errors.dart';
import 'library_download_control.dart';

/// Every download of this session — running, finished and failed — reachable
/// from the shell header on any tab.
abstract final class LibraryDownloadsSheet {
  static Future<void> show(BuildContext context) => AppSheet.showContent<void>(
    context: context,
    builder: (context, scrollController) =>
        _LibraryDownloadsView(scrollController: scrollController),
  );
}

class _LibraryDownloadsView extends ConsumerWidget {
  const _LibraryDownloadsView({required this.scrollController});

  final ScrollController scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final downloads = ref.watch(libraryDownloadsProvider);
    final notifier = ref.read(libraryDownloadsProvider.notifier);
    // Newest first.
    final entries = downloads.entries.toList().reversed.toList();
    final hasFinished = entries.any((entry) => !entry.value.isActive);

    String status(LibraryDownload download) => switch (download.status) {
      LibraryDownloadStatus.downloading => switch (download.progress) {
        final progress? => '${(progress * 100).round()}%',
        null => l10n.libraryDownloading,
      },
      LibraryDownloadStatus.done => l10n.libraryDownloaded,
      LibraryDownloadStatus.failed => libraryErrorMessage(
        l10n,
        download.error ?? l10n.libraryDownloadFailed,
      ),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: AppText(
                  l10n.libraryDownloadsTitle,
                  variant: AppTextVariant.title,
                ),
              ),
              if (hasFinished)
                AppButton(
                  size: AppButtonSize.sm,
                  variant: AppButtonVariant.ghost,
                  mainAxisSize: MainAxisSize.min,
                  onPressed: notifier.clearFinished,
                  child: Text(l10n.libraryClearFinished),
                ),
            ],
          ),
        ),
        if (entries.isEmpty)
          AppEmptyState(
            icon: AppIcons.download,
            message: l10n.libraryDownloadsEmpty,
          )
        else
          Flexible(
            child: ListView(
              controller: scrollController,
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              children: [
                AppListGroup(
                  framed: false,
                  children: [
                    for (final MapEntry(:key, value: download) in entries)
                      AppListRow(
                        key: ValueKey(key),
                        title: download.book.title,
                        subtitle:
                            '${download.file.format.label} · '
                            '${status(download)}',
                        leading: switch (download.status) {
                          LibraryDownloadStatus.failed => AppIcons.fileWarning,
                          LibraryDownloadStatus.done => AppIcons.check,
                          LibraryDownloadStatus.downloading =>
                            AppIcons.download,
                        },
                        trailing: LibraryDownloadControl(
                          book: download.book,
                          file: download.file,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
