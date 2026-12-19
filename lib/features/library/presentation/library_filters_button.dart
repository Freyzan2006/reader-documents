import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../data/models/library_query.dart';
import '../data/repositories/library_repository.dart';
import 'library_filters_sheet.dart';

class LibraryFiltersButton extends StatelessWidget {
  const LibraryFiltersButton({
    required this.query,
    required this.apis,
    required this.onPressed,
    super.key,
  });

  final LibraryQuery query;
  final List<LibraryApiInfo> apis;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final apiLabels = {for (final api in apis) api.id: api.label};
    final summary = [
      if (query.field != LibrarySearchField.all)
        librarySearchFieldLabel(l10n, query.field),
      if (query.formats.isNotEmpty)
        query.formats.map((format) => format.label).join(', '),
      if (query.apis.isNotEmpty)
        query.apis.map((id) => apiLabels[id] ?? id).join(', '),
    ];
    final count =
        (query.field == LibrarySearchField.all ? 0 : 1) +
        query.formats.length +
        query.apis.length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        spacing: AppSpacing.md,
        children: [
          AppChip(
            label: l10n.libraryFiltersTitle,
            icon: AppIcons.listChecks,
            count: count == 0 ? null : count,
            selected: count > 0,
            onPressed: onPressed,
          ),
          if (summary.isNotEmpty)
            Expanded(
              child: AppText(
                summary.join(' · '),
                variant: AppTextVariant.caption,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }
}
