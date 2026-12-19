import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../application/library_providers.dart';
import '../application/library_search_notifier.dart';
import '../data/models/library_query.dart';
import '../data/repositories/library_repository.dart';
import 'library_book_sheet.dart';
import 'library_book_tile.dart';
import 'library_errors.dart';
import 'library_filters_button.dart';
import 'library_filters_sheet.dart';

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
  static const _searchDelay = Duration(milliseconds: 600);

  Timer? _searchTimer;
  late final _searchController = TextEditingController(
    text: ref.read(libraryQueryProvider).text,
  );

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    _search(ref.read(libraryQueryProvider));
  }

  void _search(LibraryQuery query) {
    _searchTimer?.cancel();
    ref.read(librarySearchProvider.notifier).search(query);
  }

  void _scheduleSearch() {
    _searchTimer?.cancel();
    _searchTimer = Timer(_searchDelay, () {
      if (mounted) _search(ref.read(libraryQueryProvider));
    });
  }

  void _updateText(String text) {
    final query = ref.read(libraryQueryProvider).withText(text);
    ref.read(libraryQueryProvider.notifier).update(query);
    if (query.isBlank) {
      _search(query);
      return;
    }
    _scheduleSearch();
  }

  void _updateFilter(LibraryQuery query) {
    if (query == ref.read(libraryQueryProvider) &&
        query == ref.read(librarySearchProvider).query) {
      return;
    }
    ref.read(libraryQueryProvider.notifier).update(query);
    _search(query);
  }

  Future<void> _openFilters(List<LibraryApiInfo> apis) async {
    _searchTimer?.cancel();
    final result = await LibraryFiltersSheet.show(
      context: context,
      query: ref.read(libraryQueryProvider),
      apis: apis,
    );
    if (!mounted) return;
    if (result != null) {
      _updateFilter(result);
    } else if (ref.read(libraryQueryProvider) !=
        ref.read(librarySearchProvider).query) {
      _scheduleSearch();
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
                  onChanged: _updateText,
                  onSubmitted: (_) => _submit(),
                ),
              ),
              const AppGap.md(),
              LibraryFiltersButton(
                query: query,
                apis: apis,
                onPressed: () => _openFilters(apis),
              ),
              const AppGap.lg(),
              _LibraryResults(apis: apis, editedQuery: query),
            ],
          ),
        ),
      ),
    );
  }
}

class _LibraryResults extends ConsumerWidget {
  const _LibraryResults({required this.apis, required this.editedQuery});

  static const _skeletonRows = 6;

  final List<LibraryApiInfo> apis;
  final LibraryQuery editedQuery;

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

    if (editedQuery != search.query) {
      return Column(
        children: [
          for (var i = 0; i < _skeletonRows; i++) const _LibraryBookSkeleton(),
        ],
      );
    }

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
      if (search.failedApis.isNotEmpty) {
        return inset(
          AppAlert(
            title: Text(
              l10n.libraryPartialError(
                search.failedApis.map(_label).join(', '),
              ),
            ),
          ),
        );
      }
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
