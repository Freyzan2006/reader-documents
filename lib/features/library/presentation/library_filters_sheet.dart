import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../data/models/library_format.dart';
import '../data/models/library_query.dart';
import '../data/repositories/library_repository.dart';

String librarySearchFieldLabel(
  AppLocalizations l10n,
  LibrarySearchField field,
) => switch (field) {
  LibrarySearchField.all => l10n.librarySearchAll,
  LibrarySearchField.author => l10n.librarySearchAuthor,
  LibrarySearchField.title => l10n.librarySearchTitle,
};

abstract final class LibraryFiltersSheet {
  static Future<LibraryQuery?> show({
    required BuildContext context,
    required LibraryQuery query,
    required List<LibraryApiInfo> apis,
  }) => AppSheet.showContent<LibraryQuery>(
    context: context,
    dismissLabel: AppLocalizations.of(context)!.libraryFiltersTitle,
    builder: (context, scrollController) => _FiltersView(
      query: query,
      apis: apis,
      scrollController: scrollController,
    ),
  );
}

class _FiltersView extends StatefulWidget {
  const _FiltersView({
    required this.query,
    required this.apis,
    required this.scrollController,
  });

  final LibraryQuery query;
  final List<LibraryApiInfo> apis;
  final ScrollController scrollController;

  @override
  State<_FiltersView> createState() => _FiltersViewState();
}

class _FiltersViewState extends State<_FiltersView> {
  late LibrarySearchField _field;
  late Set<LibraryFormat> _formats;
  late Set<String> _apis;

  @override
  void initState() {
    super.initState();
    _field = widget.query.field;
    _formats = widget.query.formats.isEmpty
        ? LibraryFormat.values.toSet()
        : {...widget.query.formats};
    _apis = widget.query.apis.isEmpty
        ? widget.apis.map((api) => api.id).toSet()
        : {...widget.query.apis};
  }

  void _reset() => setState(() {
    _field = LibrarySearchField.all;
    _formats = LibraryFormat.values.toSet();
    _apis = widget.apis.map((api) => api.id).toSet();
  });

  void _toggleFormat(LibraryFormat format) {
    final next = _toggleSelection(_formats, format);
    if (next != null) setState(() => _formats = next);
  }

  void _toggleApi(String id) {
    final next = _toggleSelection(_apis, id);
    if (next != null) setState(() => _apis = next);
  }

  static Set<T>? _toggleSelection<T>(Set<T> selected, T value) {
    if (selected.length == 1 && selected.contains(value)) return null;
    final next = {...selected};
    if (!next.add(value)) next.remove(value);
    return next;
  }

  void _apply() => Navigator.of(context).pop(
    LibraryQuery(
      text: widget.query.text,
      field: _field,
      formats: _formats.length == LibraryFormat.values.length
          ? const {}
          : _formats,
      apis: _apis.length == widget.apis.length ? const {} : _apis,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Semantics(
            header: true,
            child: AppText(
              l10n.libraryFiltersTitle,
              variant: AppTextVariant.title,
            ),
          ),
        ),
        Flexible(
          child: ListView(
            controller: widget.scrollController,
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            children: [
              _FilterSection(
                title: l10n.libraryFiltersSearchIn,
                children: [
                  for (final field in LibrarySearchField.values)
                    _FilterRow(
                      title: librarySearchFieldLabel(l10n, field),
                      subtitle: switch (field) {
                        LibrarySearchField.all => l10n.librarySearchAllHint,
                        LibrarySearchField.author =>
                          l10n.librarySearchAuthorHint,
                        LibrarySearchField.title => l10n.librarySearchTitleHint,
                      },
                      icon: switch (field) {
                        LibrarySearchField.all => AppIcons.search,
                        LibrarySearchField.author => AppIcons.user,
                        LibrarySearchField.title => AppIcons.bookOpen,
                      },
                      selected: _field == field,
                      singleChoice: true,
                      onTap: () => setState(() => _field = field),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              _FilterSection(
                title: l10n.libraryFiltersFormats,
                children: [
                  for (final format in LibraryFormat.values)
                    _FilterRow(
                      title: format.label,
                      subtitle: '.${format.extension}',
                      icon: AppIcons.fileText,
                      selected: _formats.contains(format),
                      onTap: () => _toggleFormat(format),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              _FilterSection(
                title: l10n.libraryFiltersSources,
                children: [
                  for (final api in widget.apis)
                    _FilterRow(
                      title: api.label,
                      subtitle: api.formats
                          .map((format) => format.label)
                          .join(' · '),
                      icon: AppIcons.library,
                      selected: _apis.contains(api.id),
                      onTap: () => _toggleApi(api.id),
                    ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              AppButton(
                variant: AppButtonVariant.ghost,
                mainAxisSize: MainAxisSize.min,
                onPressed: _reset,
                child: Text(l10n.libraryFiltersReset),
              ),
              Expanded(
                child: AppButton(
                  onPressed: _apply,
                  child: Text(l10n.libraryFiltersApply),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.singleChoice = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final bool singleChoice;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: selected,
    inMutuallyExclusiveGroup: singleChoice,
    child: AppListRow(
      title: title,
      subtitle: subtitle,
      leading: icon,
      trailing: singleChoice
          ? AppRadioDot(selected: selected)
          : AppCheckMark(checked: selected),
      onTap: onTap,
    ),
  );
}

class _FilterSection extends StatelessWidget {
  const _FilterSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpacing.sm,
    children: [
      Semantics(
        header: true,
        child: AppText(title, variant: AppTextVariant.overline),
      ),
      AppListGroup(children: children),
    ],
  );
}
