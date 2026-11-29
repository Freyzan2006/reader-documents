import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quick_actions/quick_actions.dart';
import 'package:reader_documents/features/documents/application/document_shortcuts.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import '../../application/documents_providers.dart';

List<ShortcutItem> buildRecentShortcutItems(
  Iterable<DocumentFile> files,
  String? Function(String path) titleFor,
) => [
  for (final file in files.take(DocumentShortcuts.maxCount))
    ShortcutItem(
      type: DocumentShortcuts.typeFor(file.path),
      localizedTitle: titleFor(file.path) ?? file.name,
    ),
];

class RecentDocumentShortcuts extends ConsumerStatefulWidget {
  const RecentDocumentShortcuts({super.key});

  @override
  ConsumerState<RecentDocumentShortcuts> createState() =>
      _RecentDocumentShortcutsState();
}

class _RecentDocumentShortcutsState
    extends ConsumerState<RecentDocumentShortcuts> {
  String? _publishedSignature;

  @override
  Widget build(BuildContext context) {
    final recent = ref.watch(recentDocumentsProvider);
    if (!recent.hasValue) return const SizedBox.shrink();
    final items = buildRecentShortcutItems(
      recent.value!,
      (path) => ref.watch(documentTitleProvider(path)),
    );
    final signature = items
        .map((item) => '${item.type}\u0000${item.localizedTitle}')
        .join('\u0001');

    if (signature != _publishedSignature) {
      _publishedSignature = signature;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(DocumentShortcuts.setItems(items));
      });
    }

    return const SizedBox.shrink();
  }
}
