import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/controllers/document_bookmarks_controller.dart';
import 'package:reader_documents/features/documents/application/controllers/document_highlights_controller.dart';
import 'package:reader_documents/features/documents/data/models/document_highlight.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../actions/document_highlight_note_prompt.dart';
import '../contract/document_viewer_controller.dart';
import 'document_bookmarks.dart';
import 'document_minimap.dart';
import 'document_outline.dart';

enum DocumentNavigatorTab { pages, outline, bookmarks, highlights }

abstract final class DocumentNavigatorSheet {
  static void show({
    required BuildContext context,
    required DocumentPageNavigation controller,
    required DocumentBookmarksController bookmarks,
    required DocumentHighlightsController highlights,
    DocumentNavigatorTab? tab,
  }) => AppRotatedSheet.show(
    context: context,
    initialSize: 0.7,
    builder: (context, _, dismiss) => _DocumentNavigatorTabs(
      controller: controller,
      bookmarks: bookmarks,
      highlights: highlights,
      initialTab:
          tab ??
          (controller.outline.isEmpty
              ? DocumentNavigatorTab.pages
              : DocumentNavigatorTab.outline),
      onDismiss: dismiss,
    ),
  );
}

class _DocumentNavigatorTabs extends StatelessWidget {
  const _DocumentNavigatorTabs({
    required this.controller,
    required this.bookmarks,
    required this.highlights,
    required this.initialTab,
    required this.onDismiss,
  });

  final DocumentPageNavigation controller;
  final DocumentBookmarksController bookmarks;
  final DocumentHighlightsController highlights;
  final DocumentNavigatorTab initialTab;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AppTabs(
      expands: true,
      scrollable: true,
      initialIndex: initialTab.index,
      tabs: [
        for (final tab in DocumentNavigatorTab.values)
          switch (tab) {
            DocumentNavigatorTab.pages => AppTab(
              label: l10n.pdfMenuPages,
              child: ListenableBuilder(
                listenable: bookmarks,
                builder: (context, _) => DocumentMinimap(
                  controller: controller,
                  bookmarkPages: {
                    for (final bookmark in bookmarks.value) bookmark.pageNumber,
                  },
                  onDismiss: onDismiss,
                ),
              ),
            ),
            DocumentNavigatorTab.outline => AppTab(
              label: l10n.pdfMenuOutline,
              child: DocumentOutlineView(
                controller: controller,
                onDismiss: onDismiss,
              ),
            ),
            DocumentNavigatorTab.bookmarks => AppTab(
              label: l10n.pdfMenuBookmarks,
              child: DocumentBookmarksView(
                bookmarks: bookmarks,
                viewerController: controller,
                onDismiss: onDismiss,
              ),
            ),
            DocumentNavigatorTab.highlights => AppTab(
              label: l10n.exportNotesHighlightsSection,
              child: DocumentHighlightsView(
                highlights: highlights,
                viewerController: controller,
                onDismiss: onDismiss,
              ),
            ),
          },
      ],
    );
  }
}

class DocumentHighlightsView extends StatelessWidget {
  const DocumentHighlightsView({
    required this.highlights,
    required this.viewerController,
    required this.onDismiss,
    super.key,
  });

  final DocumentHighlightsController highlights;
  final DocumentPageNavigation viewerController;
  final VoidCallback onDismiss;

  void _goTo(DocumentHighlight highlight) {
    viewerController.goToPage(highlight.pageNumber);
    onDismiss();
  }

  Future<void> _edit(BuildContext context, DocumentHighlight highlight) async {
    final result = await DocumentHighlightNotePrompt.show(
      context: context,
      quote: highlight.text,
      note: highlight.note,
      canRemoveHighlight: true,
    );
    switch (result) {
      case HighlightNoteSaved(:final note):
        await highlights.setNote(highlight, note);
      case HighlightNoteRemoveHighlight():
        await highlights.remove(highlight);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: highlights,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context)!;
      final items = [...highlights.value]
        ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));

      if (items.isEmpty) {
        return Center(child: AppText(l10n.highlightsEmpty));
      }

      return ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          AppList(
            items: [
              for (final highlight in items)
                AppListItem(
                  title: highlight.text,
                  subtitle: [
                    l10n.bookmarkPageLabel(highlight.pageNumber),
                    if (highlight.note.isNotEmpty) highlight.note,
                  ].join(' · '),
                  leading: AppIcons.highlighter,
                  trailing: AppIcons.pencil,
                  trailingLabel: l10n.editHighlightNote,
                  onTap: () => _goTo(highlight),
                  onTrailingTap: () => _edit(context, highlight),
                ),
            ],
          ),
        ],
      );
    },
  );
}
