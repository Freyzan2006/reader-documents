import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../application/library_providers.dart';
import '../application/library_search_notifier.dart';
import '../data/models/library_format.dart';
import '../data/models/library_query.dart';
import '../data/repositories/library_repository.dart';
import 'library_book_sheet.dart';
import 'library_book_tile.dart';
import 'library_errors.dart';

/// The Library tab: search free online books and download them into
/// Documents.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  /// Start loading the next page this close to the end of the list.
  static const _loadMoreExtent = 600.0;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  late final _searchController = TextEditingController(
    text: ref.read(libraryQueryProvider).text,
  );

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    ref
        .read(librarySearchProvider.notifier)
        .search(ref.read(libraryQueryProvider));
  }

  void _update(LibraryQuery query, {bool resubmit = false}) {
    ref.read(libraryQueryProvider.notifier).update(query);
    final submitted = ref.read(librarySearchProvider);
    if (query.isBlank) {
      if (submitted.status != LibrarySearchStatus.idle) {
        ref.read(librarySearchProvider.notifier).search(query);
      }
    } else if (resubmit && submitted.status != LibrarySearchStatus.idle) {
      ref.read(librarySearchProvider.notifier).search(query);
    }
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.axis == Axis.vertical &&
        notification.metrics.extentAfter < LibraryScreen._loadMoreExtent) {
      final search = ref.read(librarySearchProvider);
      if (search.error == null) {
        ref.read(librarySearchProvider.notifier).loadMore();
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final query = ref.watch(libraryQueryProvider);
    final apis = ref.watch(libraryRepositoryProvider).apis;

    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: AppScrollArea(
        child: Padding(
          padding: EdgeInsets.only(
            top: AppHeader.topInset(context),
            bottom: AppBottomNav.bottomInset(context) + AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppLargeTitle(
                title: l10n.libraryTitle,
                summary: l10n.librarySummary(
                  apis.map((api) => api.label).join(' · '),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: AppSearchField(
                  controller: _searchController,
                  hint: l10n.librarySearchHint,
                  clearLabel: l10n.clear,
                  onChanged: (value) => _update(query.withText(value)),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              const AppGap.md(),
              AppChipBar(
                children: [
                  for (final format in LibraryFormat.values)
                    AppChip(
                      label: format.label,
                      selected: query.formats.contains(format),
                      onPressed: () =>
                          _update(query.toggleFormat(format), resubmit: true),
                    ),
                  for (final api in apis)
                    AppChip(
                      label: api.label,
                      selected: query.apis.contains(api.id),
                      onPressed: () =>
                          _update(query.toggleApi(api.id), resubmit: true),
                    ),
                ],
              ),
              const AppGap.lg(),
              _LibraryResults(apis: apis),
            ],
          ),
        ),
      ),
    );
  }
}

class _LibraryResults extends ConsumerWidget {
  const _LibraryResults({required this.apis});

  static const _skeletonRows = 6;

  final List<LibraryApiInfo> apis;

  String _label(String apiId) => apis
      .firstWhere(
        (api) => api.id == apiId,
        orElse: () => LibraryApiInfo(id: apiId, label: apiId, formats: {}),
      )
      .label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final search = ref.watch(librarySearchProvider);
    final notifier = ref.read(librarySearchProvider.notifier);

    Widget inset(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: child,
    );
    Widget retryButton(String label) => AppButton(
      size: AppButtonSize.sm,
      variant: AppButtonVariant.outline,
      mainAxisSize: MainAxisSize.min,
      onPressed: notifier.retry,
      child: Text(label),
    );

    switch (search.status) {
      case LibrarySearchStatus.idle:
        return AppEmptyState(
          icon: AppIcons.library,
          message: l10n.libraryIntroTitle,
          description: l10n.libraryIntroBody,
        );
      case LibrarySearchStatus.loading:
        return Column(
          children: [
            for (var i = 0; i < _skeletonRows; i++)
              const _LibraryBookSkeleton(),
          ],
        );
      case LibrarySearchStatus.failed:
        return inset(
          AppAlert(
            variant: AppAlertVariant.destructive,
            title: Text(l10n.librarySearchError),
            subtitle: Text(libraryErrorMessage(l10n, search.error!)),
            action: retryButton(l10n.retry),
          ),
        );
      case LibrarySearchStatus.ready || LibrarySearchStatus.loadingMore:
        break;
    }

    if (search.books.isEmpty && !search.hasMore) {
      return AppEmptyState(
        icon: AppIcons.search,
        message: l10n.libraryNoResults,
        description: l10n.libraryNoResultsBody,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (search.failedApis.isNotEmpty) ...[
          inset(
            AppAlert(
              title: Text(
                l10n.libraryPartialError(
                  search.failedApis.map(_label).join(', '),
                ),
              ),
            ),
          ),
          const AppGap.sm(),
        ],
        for (final book in search.books)
          LibraryBookTile(
            key: ValueKey(book.key),
            book: book,
            apiLabel: _label(book.apiId),
            onTap: () => LibraryBookSheet.show(
              context: context,
              book: book,
              apiLabel: _label(book.apiId),
            ),
          ),
        const AppGap.md(),
        if (search.status == LibrarySearchStatus.loadingMore)
          const Center(child: AppSpinner())
        else if (search.error != null)
          inset(
            AppAlert(
              variant: AppAlertVariant.destructive,
              title: Text(l10n.libraryLoadMoreError),
              subtitle: Text(libraryErrorMessage(l10n, search.error!)),
              action: retryButton(l10n.retry),
            ),
          )
        else if (search.hasMore)
          Center(child: retryButton(l10n.libraryLoadMore)),
      ],
    );
  }
}

class _LibraryBookSkeleton extends StatelessWidget {
  const _LibraryBookSkeleton();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.sm,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.md,
      children: [
        AppSkeleton(
          width: LibraryBookTile.coverWidth,
          height: LibraryBookTile.coverHeight,
        ),
        Expanded(child: AppSkeletonText(lines: 3)),
      ],
    ),
  );
}
