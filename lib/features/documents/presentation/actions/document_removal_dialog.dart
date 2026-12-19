import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/l10n/app_localizations.dart';

import '../../application/documents_providers.dart';
import '../../data/models/document_file.dart';
import '../../data/models/document_origin.dart';
import '../../data/models/document_removal.dart';

class DocumentRemovalPrompt {
  DocumentRemovalPrompt(Map<DocumentFile, DocumentOrigin> origins)
    : _origins = Map.unmodifiable(origins);

  final Map<DocumentFile, DocumentOrigin> _origins;

  Iterable<DocumentFile> get files => _origins.keys;

  bool get _single => _origins.length == 1;

  bool get _onlyInApp => _origins.values.every((origin) => origin.onlyInApp);

  int get deletableOriginals =>
      _origins.values.where((origin) => origin.canDeleteOriginal).length;

  String? get highlightedName => _single ? files.first.name : null;

  String title(AppLocalizations l10n) => switch ((_single, _onlyInApp)) {
    (true, true) => l10n.deleteDocumentTitle,
    (true, false) => l10n.removeDocumentTitle,
    (false, true) => l10n.deleteSelectedTitle(_origins.length),
    (false, false) => l10n.removeSelectedTitle(_origins.length),
  };

  String body(AppLocalizations l10n, {required bool deleteOriginals}) {
    if (!_single) {
      if (deleteOriginals) {
        return l10n.deleteSelectedEverywhereBody(deletableOriginals);
      }
      return _onlyInApp ? l10n.deleteSelectedBody : l10n.removeSelectedBody;
    }
    final name = files.first.name;
    if (deleteOriginals) return l10n.deleteDocumentEverywhereBody(name);
    return switch (_origins.values.first.source) {
      DocumentSource.app => l10n.deleteDocumentBody(name),
      DocumentSource.device => l10n.removeDocumentBody(name),
      DocumentSource.unknown => l10n.removeUnknownDocumentBody(name),
    };
  }

  String? option(AppLocalizations l10n) => switch (deletableOriginals) {
    0 => null,
    _ when _single => l10n.deleteOriginalOption,
    final count => l10n.deleteOriginalsOption(count),
  };

  String confirmLabel(AppLocalizations l10n, {required bool deleteOriginals}) =>
      _onlyInApp || deleteOriginals ? l10n.delete : l10n.removeAction;
}

abstract final class DocumentRemovalDialog {
  static Future<DocumentRemoval?> show(
    BuildContext context,
    Iterable<DocumentFile> files,
  ) async {
    final origins = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(documentOriginsRepositoryProvider);
    final prompt = DocumentRemovalPrompt({
      for (final file in files) file: await origins.originOf(file.path),
    });
    if (!context.mounted || prompt.files.isEmpty) return null;

    final l10n = AppLocalizations.of(context)!;
    final deleteOriginals = ValueNotifier(false);
    final confirmed = await AppDialog.show<bool>(
      context: context,
      title: Text(prompt.title(l10n)),
      body: ValueListenableBuilder(
        valueListenable: deleteOriginals,
        builder: (context, value, _) => _RemovalBody(
          prompt: prompt,
          deleteOriginals: value,
          onDeleteOriginalsChanged: (next) => deleteOriginals.value = next,
        ),
      ),
      actions: [
        AppButton(
          variant: AppButtonVariant.outline,
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        ValueListenableBuilder(
          valueListenable: deleteOriginals,
          builder: (context, value, _) => AppButton(
            variant: AppButtonVariant.danger,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(prompt.confirmLabel(l10n, deleteOriginals: value)),
          ),
        ),
      ],
    );
    if (confirmed != true) return null;
    return DocumentRemoval(
      prompt.files.map((file) => file.path),
      deleteOriginals: deleteOriginals.value,
    );
  }
}

class _RemovalBody extends StatelessWidget {
  const _RemovalBody({
    required this.prompt,
    required this.deleteOriginals,
    required this.onDeleteOriginalsChanged,
  });

  final DocumentRemovalPrompt prompt;
  final bool deleteOriginals;
  final ValueChanged<bool> onDeleteOriginalsChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final option = prompt.option(l10n);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.md,
      children: [
        _HighlightedText(
          text: prompt.body(l10n, deleteOriginals: deleteOriginals),
          highlight: prompt.highlightedName,
        ),
        if (option != null)
          AppCheckbox(
            value: deleteOriginals,
            label: option,
            onChanged: onDeleteOriginalsChanged,
          ),
      ],
    );
  }
}

class _HighlightedText extends StatelessWidget {
  const _HighlightedText({required this.text, required this.highlight});

  final String text;
  final String? highlight;

  @override
  Widget build(BuildContext context) {
    final body = AppText.styleOf(context, AppTextVariant.body);
    final highlight = this.highlight;
    if (highlight == null || !text.contains(highlight)) {
      return Text(text, style: body);
    }
    final parts = text.split(highlight);
    final accent = AppText.styleOf(context, AppTextVariant.annotation);
    return Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < parts.length; i++) ...[
            if (i > 0) TextSpan(text: highlight, style: accent),
            TextSpan(text: parts[i], style: body),
          ],
        ],
      ),
    );
  }
}
