import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/features/documents/application/continue_reading_tile.dart';

import '../../application/documents_providers.dart';

String? continueReadingTileTitle(String? savedTitle, String fileName) =>
    savedTitle?.trim().isNotEmpty == true ? savedTitle : fileName;

class ContinueReadingTilePublisher extends ConsumerStatefulWidget {
  const ContinueReadingTilePublisher({super.key});

  @override
  ConsumerState<ContinueReadingTilePublisher> createState() =>
      _ContinueReadingTilePublisherState();
}

class _ContinueReadingTilePublisherState
    extends ConsumerState<ContinueReadingTilePublisher> {
  String? _publishedSignature;

  @override
  Widget build(BuildContext context) {
    final recent = ref.watch(mostRecentDocumentProvider);
    if (!recent.hasValue) return const SizedBox.shrink();

    final file = recent.value;
    final title = file == null
        ? null
        : continueReadingTileTitle(
            ref.watch(documentTitleProvider(file.path)),
            file.name,
          );
    final signature = file == null ? '' : '${file.path}\u0000$title';

    if (signature != _publishedSignature) {
      _publishedSignature = signature;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(ContinueReadingTile.update(file?.path, title));
      });
    }

    return const SizedBox.shrink();
  }
}
